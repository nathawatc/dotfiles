#include <iostream>
#include <sstream>
#include <string>
#include <vector>
#include <thread>
#include <mutex>
#include <atomic>
#include <algorithm>
#include <cstdlib>

const std::string RED    = "\033[0;31m";
const std::string GREEN  = "\033[0;32m";
const std::string YELLOW = "\033[1;33m";
const std::string CYAN   = "\033[0;36m";
const std::string NC     = "\033[0m";

std::mutex printMutex;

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

struct PkgResult {
    std::string name;
    std::string requiredBy;
};

void parseBlock(const std::string& block, std::vector<std::string>& orphans) {
    std::istringstream stream(block);
    std::string line;
    std::string pkgName;
    std::string reqBy = "Unknown";
    while (std::getline(stream, line)) {
        if (line.find(':') == std::string::npos && !line.empty()) {
            pkgName = line;
        } else if (line.compare(0, 11, "Required By") == 0) {
            auto pos = line.find(':');
            if (pos != std::string::npos) {
                reqBy = line.substr(pos + 1);
                reqBy.erase(0, reqBy.find_first_not_of(" \t"));
                reqBy.erase(reqBy.find_last_not_of(" \t\r\n") + 1);
            }
        }
    }
    if (reqBy == "None" && !pkgName.empty()) {
        orphans.push_back(pkgName);
    }
}

void workerThread(const std::vector<std::string>& pkgnames, int start, int end, std::vector<std::string>& orphans) {
    for (int i = start; i < end; ++i) {
        parseBlock(pkgnames[i], orphans);
    }
}

int main() {
    std::cout << CYAN << "Starting manual orphan check..." << NC << "\n";
    std::cout << YELLOW << "Note: This loops through every dependency manually. It might take a moment." << NC << "\n";
    std::cout << "---------------------------------------------------\n";

    std::string depsOutput = runCommand("pacman -Qdq 2>/dev/null");
    std::vector<std::string> dependencies = splitLines(depsOutput);

    if (dependencies.empty()) {
        std::cout << YELLOW << "No dependency packages found or pacman is unavailable." << NC << "\n";
        return 1;
    }

    int total = static_cast<int>(dependencies.size());

    std::cout << CYAN << "Querying " << total << " packages in a single call..." << NC << "\n";

    std::ostringstream cmd;
    cmd << "pacman -Qi";
    for (const auto& d : dependencies)
        cmd << " " << d;
    cmd << " 2>/dev/null";

    std::string allOutput = runCommand(cmd.str());

    std::vector<std::string> blocks;
    std::istringstream ss(allOutput);
    std::string block;
    std::string line;
    std::string curPkg;

    while (std::getline(ss, line)) {
        if (line.find(':') == std::string::npos && !line.empty()) {
            if (!curPkg.empty() && !block.empty()) {
                blocks.push_back(block);
                block.clear();
            }
            curPkg = line;
            block = line + "\n";
        } else {
            block += line + "\n";
        }
    }
    if (!block.empty())
        blocks.push_back(block);

    int blockCount = static_cast<int>(blocks.size());
    std::vector<std::string> orphans;

    if (blockCount > 0) {
        unsigned int hwThreads = std::thread::hardware_concurrency();
        int threadCount = static_cast<int>(hwThreads > 0 ? hwThreads : 4);
        threadCount = std::min(threadCount, blockCount);

        std::cout << CYAN << "Using " << threadCount << " threads for "
                  << blockCount << " blocks." << NC << "\n";

        std::vector<std::vector<std::string>> threadOrphans(threadCount);
        std::vector<std::thread> threads;
        threads.reserve(threadCount);

        int sliceSize = blockCount / threadCount;
        int remainder = blockCount % threadCount;
        int start = 0;

        for (int t = 0; t < threadCount; ++t) {
            int end = start + sliceSize + (t < remainder ? 1 : 0);
            threads.emplace_back(workerThread,
                std::cref(blocks),
                start, end,
                std::ref(threadOrphans[t]));
            start = end;
        }

        for (auto& t : threads)
            t.join();

        for (auto& list : threadOrphans)
            orphans.insert(orphans.end(), list.begin(), list.end());

        std::sort(orphans.begin(), orphans.end());
    }

    std::cout << "\n---------------------------------------------------\n";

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

        std::ostringstream remCmd;
        remCmd << "sudo pacman -Rns";
        for (const auto& o : orphans)
            remCmd << " " << o;

        int ret = std::system(remCmd.str().c_str());
        return ret;
    } else {
        std::cout << YELLOW << "Operation cancelled." << NC << "\n";
    }

    return 0;
}