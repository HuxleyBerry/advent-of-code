#include <iostream>
#include <fstream>
#include <set>
#include <deque>
#include <cstdlib>

int main(int argc, char** argv) {
    int part = atoi(argv[1]);
    int marker_size = part == 1 ? 4 : 14;
    std::string input;
    std::ifstream is("input.txt");
    is >> input;
    std::deque<int> q {};
    for (int i = 0; i < input.length(); ++i) {
        if (q.size() == marker_size + 1) q.pop_back();
        std::set<int> q_as_set(q.rbegin(), q.rend());
        if (q_as_set.size() == marker_size) {
            std::cout << i<< "\n";
            return 0;
        }
        q.push_front(input[i]);
    }
    return 1;
}