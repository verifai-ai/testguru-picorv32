#include "Vpicorv32.h"
#include "verilated.h"
#include "verilated_vcd_c.h"
#include "verilated_cov.h"
#include <iostream>
#include <fstream>
#include <sstream>
#include <vector>
#include <string>
#include <cstdint>
#include <cctype>
#include <algorithm>

// Simple memory model supporting flexible hex formats
class Memory {
public:
    std::vector<uint32_t> mem;
    
    Memory() : mem(256 * 1024 / 4, 0) {} // 256KB
    
    void load_hex(const char* filename) {
        std::ifstream f(filename);
        if (!f.is_open()) {
            std::cerr << "Could not open " << filename << std::endl;
            return;
        }
        
        std::string raw_line;
        uint32_t current_byte_addr = 0;
        
        while (std::getline(f, raw_line)) {
            // Strip comments starting with // or #
            size_t cpos = raw_line.find("//");
            if (cpos != std::string::npos) raw_line = raw_line.substr(0, cpos);
            cpos = raw_line.find('#');
            if (cpos != std::string::npos) raw_line = raw_line.substr(0, cpos);
            
            // Trim whitespace
            size_t first = raw_line.find_first_not_of(" \t\r\n");
            if (first == std::string::npos) continue;
            size_t last = raw_line.find_last_not_of(" \t\r\n");
            std::string line = raw_line.substr(first, last - first + 1);
            if (line.empty()) continue;
            
            // Check for @addr
            if (line[0] == '@') {
                std::istringstream ss(line.substr(1));
                std::string addr_str;
                if (ss >> addr_str) {
                    current_byte_addr = std::strtoul(addr_str.c_str(), nullptr, 16);
                    std::string token;
                    while (ss >> token) {
                        process_token(token, current_byte_addr);
                    }
                }
                continue;
            }
            
            // Check for addr: format (e.g. 00000000: 00000513)
            size_t colon_pos = line.find(':');
            if (colon_pos != std::string::npos) {
                std::string addr_part = line.substr(0, colon_pos);
                std::string rest = line.substr(colon_pos + 1);
                current_byte_addr = std::strtoul(addr_part.c_str(), nullptr, 16);
                std::istringstream ss(rest);
                std::string token;
                while (ss >> token) {
                    process_token(token, current_byte_addr);
                }
                continue;
            }
            
            // Check for addr_data format (e.g. 00000000_00c00093)
            size_t under_pos = line.find('_');
            if (under_pos != std::string::npos && line.find(' ') == std::string::npos) {
                std::string addr_part = line.substr(0, under_pos);
                std::string data_part = line.substr(under_pos + 1);
                current_byte_addr = std::strtoul(addr_part.c_str(), nullptr, 16);
                process_token(data_part, current_byte_addr);
                continue;
            }
            
            // Standard line with space-separated tokens
            std::istringstream ss(line);
            std::string token;
            while (ss >> token) {
                process_token(token, current_byte_addr);
            }
        }
        std::cout << "Loaded up to " << current_byte_addr << " bytes from " << filename << std::endl;
    }
    
        void write_byte(uint32_t byte_addr, uint8_t val) {
        uint32_t word_idx = byte_addr / 4;
        uint32_t byte_offset = byte_addr % 4;
        if (word_idx < mem.size()) {
            uint32_t mask = ~(0xFFu << (byte_offset * 8));
            mem[word_idx] = (mem[word_idx] & mask) | ((uint32_t)val << (byte_offset * 8));
        }
    }
    
    void process_token(const std::string& token, uint32_t& current_byte_addr) {
        if (token.empty()) return;
        
        uint32_t val = std::strtoul(token.c_str(), nullptr, 16);
        if (token.length() <= 2) {
            write_byte(current_byte_addr++, val & 0xFF);
        } else if (token.length() <= 4) {
            write_byte(current_byte_addr++, val & 0xFF);
            write_byte(current_byte_addr++, (val >> 8) & 0xFF);
        } else {
            write_byte(current_byte_addr++, val & 0xFF);
            write_byte(current_byte_addr++, (val >> 8) & 0xFF);
            write_byte(current_byte_addr++, (val >> 16) & 0xFF);
            write_byte(current_byte_addr++, (val >> 24) & 0xFF);
        }
    }
    
    uint32_t read(uint32_t addr) {
        addr = addr & 0xFFFFFFFC; // Word align
        if (addr/4 < mem.size()) {
            return mem[addr/4];
        }
        return 0;
    }
    
    void write(uint32_t addr, uint32_t data, uint8_t strb) {
        addr = addr & 0xFFFFFFFC;
        if (addr/4 < mem.size()) {
            uint32_t old = mem[addr/4];
            uint32_t mask = 0;
            if (strb & 1) mask |= 0x000000FF;
            if (strb & 2) mask |= 0x0000FF00;
            if (strb & 4) mask |= 0x00FF0000;
            if (strb & 8) mask |= 0xFF000000;
            mem[addr/4] = (old & ~mask) | (data & mask);
        }
    }
};

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Verilated::traceEverOn(true);
    
    if (argc < 2) {
        std::cerr << "Usage: " << argv[0] << " <firmware.hex>" << std::endl;
        return 1;
    }
    
    Memory mem;
    mem.load_hex(argv[1]);
    
    Vpicorv32* top = new Vpicorv32;
    VerilatedVcdC* tfp = new VerilatedVcdC;
    
    top->trace(tfp, 99);
    tfp->open("coverage.vcd");
    
    // Initialize
    top->clk = 0;
    top->resetn = 0;
    top->mem_ready = 0;
    top->mem_rdata = 0;
    top->pcpi_valid = 0;
    top->pcpi_ready = 0;
    top->pcpi_rd = 0;
    top->irq = 0;
    
    uint64_t time_step = 0;
    int cycles = 0;
    bool done = false;
    
    // Reset for 10 cycles
    for (int i = 0; i < 20; i++) {
        top->clk = i % 2;
        top->eval();
        tfp->dump(time_step++);
    }
    
    top->resetn = 1;
    
    // Run simulation
    while (!done && cycles < 100000) {
        // Posedge
        top->clk = 1;
        
        // Handle memory interface
        if (top->mem_valid && !top->mem_ready) {
            top->mem_ready = 1;
            if (top->mem_wstrb) {
                // Write
                mem.write(top->mem_addr, top->mem_wdata, top->mem_wstrb);
            } else {
                // Read
                top->mem_rdata = mem.read(top->mem_addr);
            }
        } else {
            top->mem_ready = 0;
        }
        
        // Stimulate external interrupt on lines 4-7 periodically
        if (cycles >= 50 && cycles <= 60) {
            top->irq = 0x00000010; // IRQ 4
        } else if (cycles >= 120 && cycles <= 130) {
            top->irq = 0x00000020; // IRQ 5
        } else {
            top->irq = 0x00000000;
        }
        
        // Check for trap (test done or error)
        if (top->trap) {
            done = true;
        }
        
        top->eval();
        tfp->dump(time_step++);
        
        // Negedge
        top->clk = 0;
        top->eval();
        tfp->dump(time_step++);
        
        cycles++;
    }
    
    std::cout << "Simulation completed after " << cycles << " cycles" << std::endl;
    if (top->trap) {
        std::cout << "TRAP signal asserted (test done)" << std::endl;
    }
    
    tfp->close();
    
    // Write coverage data
    VerilatedCov::write("coverage.dat");
    
    delete top;
    delete tfp;
    return 0;
}
