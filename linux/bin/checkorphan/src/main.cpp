#include <algorithm>
#include <alpm.h>
#include <iostream>
#include <string>
#include <vector>

const char *color_cyan   = "\033[0;36m";
const char *color_red    = "\033[0;31m";
const char *color_green  = "\033[0;32m";
const char *color_yellow = "\033[1;33m";
const char *color_nc     = "\033[0m";

int main() {
    alpm_errno_t   err;
    alpm_handle_t *handle = alpm_initialize("/", "/var/lib/pacman/", &err);
    if (!handle) {
        std::cerr << color_red << "Failed to initialize libalpm: " << alpm_strerror(err) << color_nc
                  << "\n";
        return 1;
    }

    alpm_db_t *localdb = alpm_get_localdb(handle);
    if (!localdb) {
        std::cerr << color_red << "Failed to get local database" << color_nc << "\n";
        alpm_release(handle);
        return 1;
    }

    alpm_list_t *pkgcache = alpm_db_get_pkgcache(localdb);
    if (!pkgcache) {
        std::cerr << color_red << "Failed to get package cache" << color_nc << "\n";
        alpm_release(handle);
        return 1;
    }

    std::cout << color_cyan << "Checking for orphan packages..." << color_nc << "\n";

    std::vector<std::string> orphans;

    for (alpm_list_t *i = pkgcache; i; i = alpm_list_next(i)) {
        alpm_pkg_t *pkg = static_cast<alpm_pkg_t *>(i->data);

        if (alpm_pkg_get_reason(pkg) != ALPM_PKG_REASON_DEPEND)
            continue;

        alpm_list_t *requiredby = alpm_pkg_compute_requiredby(pkg);

        if (!requiredby)
            orphans.push_back(alpm_pkg_get_name(pkg));

        if (requiredby)
            alpm_list_free(requiredby);
    }

    std::sort(orphans.begin(), orphans.end());

    std::cout << "\n---------------------------------------------------\n";

    if (orphans.empty()) {
        std::cout << color_green << "No orphan packages found! Your system is clean." << color_nc
                  << "\n";
        alpm_release(handle);
        return 0;
    }

    std::cout << color_red << "Found " << orphans.size() << " orphan package(s):" << color_nc
              << "\n";
    for (const auto &o : orphans)
        std::cout << "  - " << o << "\n";

    std::cout << "---------------------------------------------------\n";

    std::cout << "Do you want to uninstall these packages? (y/N): " << std::flush;
    std::string response;
    std::getline(std::cin, response);

    if (!response.empty() && (response[0] == 'y' || response[0] == 'Y')) {
        std::cout << color_cyan << "Removing packages..." << color_nc << "\n";

        std::string remCmd = "sudo pacman -Rns";
        remCmd.reserve(remCmd.size() + orphans.size() * 64);
        for (const auto &o : orphans) {
            remCmd.append(" ");
            remCmd.append(o);
        }

        alpm_release(handle);
        return std::system(remCmd.c_str());
    }

    std::cout << color_yellow << "Operation cancelled." << color_nc << "\n";
    alpm_release(handle);
    return 0;
}
