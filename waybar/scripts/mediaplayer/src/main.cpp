/*
 * ----------------------------------------------------------------------------
 * Ported to C++ by: Nathawat
 * Original Python implementation by: SibrenVasse (Nov 23, 2018)
 * Source: https://github.com/Alexays/Waybar/blob/master/resources/custom_modules/mediaplayer.py
 * Original License: MIT (Copyright (c) 2025 Alex)
 * Current License: GNU GPLv3
 * ----------------------------------------------------------------------------
 */

#include <iostream>
#include <string>
#include <vector>
#include <algorithm>
#include <csignal>
#include <fstream>
#include <getopt.h>
#include <glib.h>
#include <playerctl/playerctl.h>

// Global main loop for signal handling
GMainLoop* main_loop = nullptr;

namespace Logger {
    bool enabled = false;
    int level = 30; // 30=WARN, 20=INFO, 10=DEBUG
    std::ofstream logfile;

    void init(bool en, int verbosity) {
        enabled = en;
        // Clamp to [0, 30]; higher verbosity → lower numeric level
        level = std::max((3 - verbosity) * 10, 0);
        if (enabled) {
            // Truncate on open — avoids repeated fstat syscalls from append mode
            logfile.open("/tmp/waybar-media-player.log", std::ios::out);
        }
    }

    // Single write path; inlined by the compiler when LTO is active
    inline void write(int msg_level, const char* level_str, const std::string& msg) {
        if (enabled && msg_level >= level) {
            logfile << level_str << ": " << msg << '\n';
        }
    }

    inline void debug(const std::string& msg) { write(10, "DEBUG", msg); }
    inline void info(const std::string& msg)  { write(20, "INFO",  msg); }
    inline void warn(const std::string& msg)  { write(30, "WARN",  msg); }
}

void signal_handler(int /*sig*/) {
    Logger::info("Received signal to stop, exiting");
    std::cout << '\n';
    std::cout.flush();
    if (main_loop) g_main_loop_quit(main_loop);
    exit(0);
}

// Returns a JSON-safe copy of str (escaping only the characters JSON forbids)
static std::string escape_json(const std::string& str) {
    std::string result;
    result.reserve(str.size()); // avoid repeated re-allocations
    for (const char c : str) {
        switch (c) {
            case '"':  result += "\\\""; break;
            case '\\': result += "\\\\"; break;
            case '\b': result += "\\b";  break;
            case '\f': result += "\\f";  break;
            case '\n': result += "\\n";  break;
            case '\r': result += "\\r";  break;
            case '\t': result += "\\t";  break;
            default:   result += c;
        }
    }
    return result;
}

// Returns a Pango-safe copy of str (only & needs escaping in practice here)
static std::string escape_pango(const std::string& str) {
    std::string result;
    result.reserve(str.size());
    for (const char c : str) {
        if (c == '&') result += "&amp;";
        else          result += c;
    }
    return result;
}

// Returns the player-name property; empty string on failure
static std::string get_player_name(PlayerctlPlayer* p) {
    if (!p) return {};
    gchar* name = nullptr;
    g_object_get(p, "player-name", &name, nullptr);
    std::string res = name ? name : "";
    g_free(name); // g_free is a no-op on nullptr, so the earlier null-check isn't needed
    return res;
}

class MediaPlayerApp {
public:
    std::vector<std::string> excluded_players;
    std::string selected_player;
    PlayerctlPlayerManager* manager = nullptr;
    std::vector<PlayerctlPlayer*> managed_players;

    // Parse a comma-separated exclude list into excluded_players
    void set_excluded(const std::string& ex) {
        size_t start = 0;
        size_t end   = 0;
        while ((end = ex.find(',', start)) != std::string::npos) {
            excluded_players.emplace_back(ex, start, end - start);
            start = end + 1;
        }
        if (start < ex.size()) {
            excluded_players.emplace_back(ex, start);
        }
    }

    void run() {
        Logger::info("Creating player manager");
        if (!selected_player.empty()) {
            Logger::info("Filtering for player: " + selected_player);
        }

        manager = playerctl_player_manager_new(nullptr);
        g_signal_connect(manager, "name-appeared",   G_CALLBACK(on_name_appeared_cb),   this);
        g_signal_connect(manager, "player-vanished",  G_CALLBACK(on_player_vanished_cb),  this);

        init_players();

        Logger::info("Starting main loop");
        main_loop = g_main_loop_new(nullptr, FALSE);
        g_main_loop_run(main_loop);
    }

    void init_players() {
        GList* names = nullptr;
        g_object_get(manager, "player-names", &names, nullptr);
        for (GList* l = names; l != nullptr; l = l->next) {
            const auto* name  = static_cast<PlayerctlPlayerName*>(l->data);
            const char* pname = name->name;

            if (is_excluded(pname)) continue;
            if (!selected_player.empty() && selected_player != pname) {
                Logger::debug(std::string(pname) + " is not the filtered player, skipping it");
                continue;
            }
            init_player(const_cast<PlayerctlPlayerName*>(name));
        }
        if (names) g_list_free(names);
    }

    void init_player(PlayerctlPlayerName* name) {
        Logger::info("Initialize new player: " + std::string(name->name));
        GError* err    = nullptr;
        PlayerctlPlayer* player = playerctl_player_new_from_name(name, &err);
        if (err) {
            Logger::warn("Failed to initialize player: " + std::string(err->message));
            g_error_free(err);
            return;
        }

        g_signal_connect(player, "playback-status", G_CALLBACK(on_playback_status_cb), this);
        g_signal_connect(player, "metadata",         G_CALLBACK(on_metadata_cb),        this);

        playerctl_player_manager_manage_player(manager, player);
        managed_players.push_back(player);

        on_metadata_changed(player);
    }

    void remove_player(PlayerctlPlayer* player) {
        const auto it = std::find(managed_players.begin(), managed_players.end(), player);
        if (it != managed_players.end()) {
            managed_players.erase(it);
            g_object_unref(player);
        }
    }

    // Returns the most recently added playing player, or the front player as fallback
    PlayerctlPlayer* get_first_playing_player() const {
        Logger::debug("Getting first playing player from "
                      + std::to_string(managed_players.size()) + " players");
        if (managed_players.empty()) return nullptr;

        for (auto it = managed_players.rbegin(); it != managed_players.rend(); ++it) {
            PlayerctlPlaybackStatus status = PLAYERCTL_PLAYBACK_STATUS_STOPPED;
            g_object_get(*it, "playback-status", &status, nullptr);
            if (status == PLAYERCTL_PLAYBACK_STATUS_PLAYING) return *it;
        }
        return managed_players.front();
    }

    void show_most_important_player() {
        Logger::debug("Showing most important player");
        PlayerctlPlayer* current = get_first_playing_player();
        if (current) on_metadata_changed(current);
        else          clear_output();
    }

    void clear_output() {
        std::cout << '\n';
        std::cout.flush();
    }

    void print_output(const std::string& text, PlayerctlPlayer* player) {
        Logger::debug("Writing output: " + text);
        const std::string pname = get_player_name(player);

        // Build the JSON line in one shot to minimise syscall count
        std::cout << "{\"text\": \""   << escape_json(text)
                  << "\", \"class\": \"custom-" << escape_json(pname)
                  << "\", \"alt\": \""  << escape_json(pname) << "\"}\n";
        std::cout.flush();
    }

    void on_metadata_changed(PlayerctlPlayer* player) {
        const std::string player_name = get_player_name(player);
        Logger::debug("Metadata changed for player " + player_name);

        gchar* artist_prop = playerctl_player_get_artist(player, nullptr);
        gchar* title_prop  = playerctl_player_get_title(player,  nullptr);

        // Convert once, free immediately — avoids holding GLib memory
        const std::string artist = artist_prop ? escape_pango(artist_prop) : "";
        const std::string title  = title_prop  ? escape_pango(title_prop)  : "";
        g_free(artist_prop);
        g_free(title_prop);

        std::string track_info;
        bool is_ad = false;

        // Detect Spotify ads via mpris:trackid
        if (player_name == "spotify") {
            gchar* trackid = playerctl_player_print_metadata_prop(player, "mpris:trackid", nullptr);
            if (trackid) {
                is_ad = (std::string_view(trackid).find(":ad:") != std::string_view::npos);
                g_free(trackid);
            }
        }

        if (is_ad) {
            track_info = "Advertisement";
        } else if (!artist.empty() && !title.empty()) {
            track_info.reserve(artist.size() + 3 + title.size());
            track_info  = artist;
            track_info += " - ";
            track_info += title;
        } else {
            track_info = title;
        }

        if (!track_info.empty()) {
            PlayerctlPlaybackStatus status = PLAYERCTL_PLAYBACK_STATUS_STOPPED;
            g_object_get(player, "playback-status", &status, nullptr);
            const char* icon = (status == PLAYERCTL_PLAYBACK_STATUS_PLAYING)
                               ? " "
                               : " ";
            track_info = icon + track_info;
        }

        PlayerctlPlayer* current_playing = get_first_playing_player();
        if (!current_playing || get_player_name(current_playing) == player_name) {
            print_output(track_info, player);
        } else {
            Logger::debug("Other player " + get_player_name(current_playing) + " is playing, skipping");
        }
    }

    void on_name_appeared(PlayerctlPlayerName* name) {
        Logger::info("Player has appeared: " + std::string(name->name));
        const char* pname = name->name;

        if (is_excluded(pname)) {
            Logger::debug("New player appeared, but it's in exclude list, skipping");
            return;
        }
        if (!selected_player.empty() && selected_player != pname) {
            Logger::debug("New player appeared, but it's not the selected player, skipping");
            return;
        }
        init_player(name);
    }

    void on_player_vanished(PlayerctlPlayer* player) {
        Logger::info("Player " + get_player_name(player) + " has vanished");
        remove_player(player);
        show_most_important_player();
    }

    // Static signal callbacks — thin trampolines into the instance methods
    static void on_name_appeared_cb(PlayerctlPlayerManager*, PlayerctlPlayerName* name, gpointer ud) {
        static_cast<MediaPlayerApp*>(ud)->on_name_appeared(name);
    }
    static void on_player_vanished_cb(PlayerctlPlayerManager*, PlayerctlPlayer* player, gpointer ud) {
        static_cast<MediaPlayerApp*>(ud)->on_player_vanished(player);
    }
    static void on_playback_status_cb(PlayerctlPlayer* player, PlayerctlPlaybackStatus, gpointer ud) {
        static_cast<MediaPlayerApp*>(ud)->on_metadata_changed(player);
    }
    static void on_metadata_cb(PlayerctlPlayer* player, GVariant*, gpointer ud) {
        static_cast<MediaPlayerApp*>(ud)->on_metadata_changed(player);
    }

private:
    // Centralised exclusion check — avoids duplicating the find() call in two places
    bool is_excluded(const char* pname) const {
        return std::find(excluded_players.begin(), excluded_players.end(), pname)
               != excluded_players.end();
    }
};

int main(int argc, char* argv[]) {
    signal(SIGINT,  signal_handler);
    signal(SIGTERM, signal_handler);
    signal(SIGPIPE, SIG_DFL);

    // Disable sync with C stdio — we only use std::cout, never printf/puts
    std::ios_base::sync_with_stdio(false);

    MediaPlayerApp app;
    int  verbosity      = 0;
    bool enable_logging = false;

    static const struct option long_options[] = {
        {"verbose",        no_argument,       nullptr, 'v'},
        {"exclude",        required_argument, nullptr, 'x'},
        {"player",         required_argument, nullptr, 1000},
        {"enable-logging", no_argument,       nullptr, 1001},
        {nullptr, 0, nullptr, 0}
    };

    int opt;
    int opt_index = 0;
    while ((opt = getopt_long(argc, argv, "vx:", long_options, &opt_index)) != -1) {
        switch (opt) {
            case 'v':    ++verbosity;                   break;
            case 'x':    app.set_excluded(optarg);      break;
            case 1000:   app.selected_player = optarg;  break;
            case 1001:   enable_logging = true;         break;
            default: break;
        }
    }

    Logger::init(enable_logging, verbosity);
    app.run();

    return 0;
}
