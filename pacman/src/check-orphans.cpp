#include <iostream>
#include <sstream>
#include <string>
#include <vector>
#include <thread>
#include <mutex>
#include <atomic>
#include <algorithm>
#include <cstdlib>

// ANSI color codes
const std::string RED    = "\033[0;31m";
const std::string GREEN  = "\033[0;32m";
const std::string YELLOW = "\033[1;33m";
const std::string CYAN   = "\033[0;36m";
const std::string NC     = "\033[0m";

// Protects orphan list writes and progress output
std::mutex orphanMutex;
std::mutex printMutex;

// Shared atomic counter for progress display
std::atomic<int> completedCount(0);

// Run a shell command and return its stdout as a string
std::string runCommand(const std::string& cmd) {
    std::string result;
    FILE* pipe = popen(cmd.c_str(), "r");
    if (!pipe) return "";
    char buffer[256];
    while (fgets(buffer, sizeof(buffer), pipe))
        result += buffer;
    pclose(pipe);
    return result;
}

// Split output into trimmed, non-empty lines
std::vector<std::string> splitLines(const std::string& str) {
    std::vector<std::string> lines;
    std::istringstream stream(str);
    std::string line;
    while (std::getline(stream, line)) {
        line.erase(0, line.find_first_not_of(" \t\r\n"));
        line.erase(line.find_last_not_of(" \t\r\n") + 1);
        if (!line.empty())
            lines.push_back(line);
    }
    return lines;
}

// Extract the "Required By" value from `pacman -Qi <pkg>` output
std::string getRequiredBy(const std::string& pkg) {
    std::string output = runCommand("pacman -Qi " + pkg + " 2>/dev/null");
    std::istringstream stream(output);
    std::string line;
    while (std::getline(stream, line)) {
        if (line.rfind("Required By", 0) == 0) {
            auto pos = line.find(':');
            if (pos != std::string::npos) {
                std::string value = line.substr(pos + 1);
                value.erase(0, value.find_first_not_of(" \t"));
                value.erase(value.find_last_not_of(" \t\r\n") + 1);
                return value;
            }
        }
    }
    return "";
}

// Worker: processes a slice of the dependency list [start, end)
void workerThread(
    const std::vector<std::string>& dependencies,
    int start,
    int end,
    int total,
    std::vector<std::string>& orphans)
{
    for (int i = start; i < end; ++i) {
        const std::string& pkg = dependencies[i];
        std::string reqStatus = getRequiredBy(pkg);

        int done = ++completedCount;

        // Update progress line (lock to avoid interleaved output)
        {
            std::lock_guard<std::mutex> lock(printMutex);
            std::cout << "\rChecking " << done << "/" << total
                      << ": " << pkg << "...   " << std::flush;
        }

        if (reqStatus == "None") {
            std::lock_guard<std::mutex> lock(orphanMutex);
            orphans.push_back(pkg);
        }
    }
}

int main() {
    std::cout << CYAN << "Starting manual orphan check..." << NC << "\n";
    std::cout << YELLOW << "Note: This loops through every dependency manually. It might take a moment." << NC << "\n";
    std::cout << "---------------------------------------------------\n";

    // Get all dependency-installed packages
    std::string depsOutput = runCommand("pacman -Qdq 2>/dev/null");
    std::vector<std::string> dependencies = splitLines(depsOutput);

    if (dependencies.empty()) {
        std::cout << YELLOW << "No dependency packages found or pacman is unavailable." << NC << "\n";
        return 1;
    }

    int total = static_cast<int>(dependencies.size());

    // Determine thread count — cap at total packages to avoid empty slices
    unsigned int hwThreads = std::thread::hardware_concurrency();
    int threadCount = static_cast<int>(hwThreads > 0 ? hwThreads : 4);
    threadCount = std::min(threadCount, total);

    std::cout << CYAN << "Using " << threadCount << " threads for "
              << total << " packages." << NC << "\n";

    // Per-thread orphan lists — merged after join to avoid contention
    std::vector<std::vector<std::string>> threadOrphans(threadCount);
    std::vector<std::thread> threads;
    threads.reserve(threadCount);

    // Divide packages evenly across threads
    int sliceSize = total / threadCount;
    int remainder = total % threadCount;
    int start = 0;

    for (int t = 0; t < threadCount; ++t) {
        int end = start + sliceSize + (t < remainder ? 1 : 0);
        threads.emplace_back(workerThread,
            std::cref(dependencies),
            start, end, total,
            std::ref(threadOrphans[t]));
        start = end;
    }

    // Wait for all threads to finish
    for (auto& t : threads)
        t.join();

    std::cout << "\n---------------------------------------------------\n";

    // Merge per-thread orphan lists
    std::vector<std::string> orphans;
    for (auto& list : threadOrphans)
        orphans.insert(orphans.end(), list.begin(), list.end());

    // Sort for deterministic output (threads finish out of order)
    std::sort(orphans.begin(), orphans.end());

    if (orphans.empty()) {
        std::cout << GREEN << "No orphan packages found! Your system is clean." << NC << "\n";
        return 0;
    }

    std::cout << RED << "Found " << orphans.size() << " orphan package(s):" << NC << "\n";
    for (const auto& orphan : orphans)
        std::cout << "  - " << orphan << "\n";

    std::cout << "---------------------------------------------------\n";

    std::cout << "Do you want to uninstall these packages? (y/N): " << std::flush;
    std::string response;
    std::getline(std::cin, response);

    if (!response.empty() && (response[0] == 'y' || response[0] == 'Y')) {
        std::cout << CYAN << "Removing packages..." << NC << "\n";

        std::string removeCmd = "sudo pacman -Rns";
        for (const auto& orphan : orphans)
            removeCmd += " " + orphan;

        int ret = std::system(removeCmd.c_str());
        return ret;
    } else {
        std::cout << YELLOW << "Operation cancelled." << NC << "\n";
    }

    return 0;
}
