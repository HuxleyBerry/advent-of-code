#include <iostream>
#include <fstream>
#include <vector>
#include <array>
#include <unordered_set>
#include <cstdlib>
#include <numeric>

struct Pair {
    int x;
    int y;
};

struct TraversalInformation {
    const Pair pos;
    const Pair travelDirection;
    const Pair directionToSibling;
    const int travelDistance;
    const int siblingCount;
};

int main(int argc, char** argv) {
    std::ifstream is("input.txt");
    if (!is) {
        return 1;
    }
    std::vector<std::vector<int>> grid{};
    std::string line;
    while(std::getline(is, line)) {
        std::vector<int> row{};
        for (const char c: line) {
            row.push_back(atoi(&c));
        }
        grid.push_back(row);
    }

    int height = grid.size();
    int width = grid[0].size();
    std::vector<std::vector<bool>> done(height, std::vector<bool>(width, 0));

    std::vector<TraversalInformation> traversalInformation {
        {{0,0}, {1,0}, {0,1}, width, height},
        {{width-1,0}, {-1,0}, {0,1}, width, height},
        {{0,0}, {0,1}, {1,0}, height, width},
        {{0,height-1}, {0,-1}, {1,0}, height, width}
    };

    for (const TraversalInformation& info: traversalInformation) {
        for (int i = 0; i < info.siblingCount; ++i) {
            int currentHeight = -1;
            Pair loc {info.pos.x + info.directionToSibling.x*i, info.pos.y + info.directionToSibling.y*i};
            for (int j = 0; j < info.travelDistance; ++j) {
                if (grid[loc.y][loc.x] > currentHeight) {
                    currentHeight = grid[loc.y][loc.x];
                    done[loc.y][loc.x] = true;
                }
                loc.x += info.travelDirection.x;
                loc.y += info.travelDirection.y;
            }
        }
    }
    int result = std::accumulate(done.cbegin(), done.cend(), 0, [](int acc, std::vector<bool> row){return acc + std::accumulate(row.cbegin(), row.cend(), 0, [](int acc2, bool val) {return acc2 + (val ? 1 : 0);});});
    std::cout << result << "\n";;
}
