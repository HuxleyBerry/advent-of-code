#include <iostream>
#include <fstream>
#include <cstdlib>
#include <vector>
#include <string>
#include <sstream>
#include <stack>
#include <iomanip>
#include <memory>


class Directory {
private:
    static const int LIMIT = 100000;

    int m_totalSizeOfFiles;
    std::unique_ptr<std::vector<std::shared_ptr<Directory>>> m_childDirectories;
    std::string m_name;

public:

    Directory(std::string name) : m_name {name}, m_totalSizeOfFiles {0}, m_childDirectories {std::make_unique<std::vector<std::shared_ptr<Directory>>>()} {}

    void addDirectory(std::shared_ptr<Directory> d) {
        m_childDirectories->push_back(d);
    }

    void addFile(int size) {
        m_totalSizeOfFiles += size;
    }

    std::tuple<int,int> getSizeIfUnderLimit() const {
        int total = 0;
        int trueTotal = m_totalSizeOfFiles;
        for (const std::shared_ptr<Directory>& d: *m_childDirectories) {
            auto [limitedSize, trueSize] = d->getSizeIfUnderLimit();
            total += limitedSize;
            trueTotal += trueSize;
        }
        return std::tuple<int,int>(trueTotal <= LIMIT ? total + trueTotal : total, trueTotal);
    }

    std::tuple<int,int> getSmallestSubDirectoryExceedingSize(int toExceed, int currentBest) const {
        int total = m_totalSizeOfFiles;
        for (const std::shared_ptr<Directory>& d: *m_childDirectories) {
            auto [size, best] = d->getSmallestSubDirectoryExceedingSize(toExceed, currentBest);
            total += size;
            if (size >= toExceed && best < currentBest) {
                currentBest = best;
            }
        }
        if (total < currentBest && total >= toExceed) {
            currentBest = total;
        } 
        return std::tuple<int,int>(total, currentBest);
    }

    void printDirectory(int indentation) const {
        std::cout << std::setw(indentation) << "" << "Directory " << m_name << ":\n";
        std::cout << std::setw(indentation + 1) << "" << "raw files of total size " << m_totalSizeOfFiles << "\n";
        for (const std::shared_ptr<Directory>& d: *m_childDirectories) {
            d->printDirectory(indentation + 1);
        }
    }

    void printDirectory() const {
        std::cout << std::setfill('-');
        printDirectory(0);
    }
};

int main(int argc, char** argv) {
    std::ifstream is("input.txt");
    std::string line;
    bool rootFound = false;
    std::shared_ptr<Directory> root;
    std::stack<std::shared_ptr<Directory>> dStack{};
    while (std::getline(is, line)) {
        std::istringstream iss(line);
        std::string left;
        std::string right;
        std::string rightmost;
        iss >> left;
        iss >> right;
        iss >> rightmost;
        if (right == "ls") {
            continue;
        }else if (right == "cd") {
            if (rightmost == "..") {
                dStack.pop();
            } else {
                std::shared_ptr<Directory> newDirectory {std::make_shared<Directory>(rightmost)};
                if (!rootFound) {
                    root = newDirectory;
                    rootFound = true;
                } else {
                    dStack.top()->addDirectory(newDirectory);
                }
                dStack.push(newDirectory);
            }
        } else {
            if (left != "dir") {
                dStack.top()->addFile(stoi(left));
            }
        }
    }
    root->printDirectory();
    auto [limitedSize, trueSize] = root->getSizeIfUnderLimit();
    if (argc > 1) {
        if (atoi(argv[1]) == 1) {
            std::cout << "Answer: " << limitedSize << "\n";
        } else if (atoi(argv[1]) == 2) {
            auto [a, b] = root->getSmallestSubDirectoryExceedingSize(30000000 - (70000000 - trueSize), trueSize);
            std::cout << "Answer: " << b << "\n";
        }
    }
    return 0;
}