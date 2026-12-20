`ifndef VERILATOR
module testbench;
  reg [4095:0] vcdfile;
  reg clock;
`else
module testbench(input clock, output reg genclock);
  initial genclock = 1;
`endif
  reg genclock = 1;
  reg [31:0] cycle = 0;
  wire [0:0] PI_clk = clock;
  reg [0:0] PI_pcpi_wait;
  reg [31:0] PI_irq;
  reg [0:0] PI_mem_ready;
  reg [31:0] PI_mem_rdata;
  reg [0:0] PI_pcpi_wr;
  reg [31:0] PI_pcpi_rd;
  reg [0:0] PI_pcpi_ready;
  cov_top UUT (
    .clk(PI_clk),
    .pcpi_wait(PI_pcpi_wait),
    .irq(PI_irq),
    .mem_ready(PI_mem_ready),
    .mem_rdata(PI_mem_rdata),
    .pcpi_wr(PI_pcpi_wr),
    .pcpi_rd(PI_pcpi_rd),
    .pcpi_ready(PI_pcpi_ready)
  );
`ifndef VERILATOR
  initial begin
    if ($value$plusargs("vcd=%s", vcdfile)) begin
      $dumpfile(vcdfile);
      $dumpvars(0, testbench);
    end
    #5 clock = 0;
    while (genclock) begin
      #5 clock = 0;
      #5 clock = 1;
    end
  end
`endif
  initial begin
`ifndef VERILATOR
    #1;
`endif
    // UUT.cpu.$auto$async2sync.\cc:107:execute$4569  = 1'b0;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4567  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4585  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4591  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4597  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4621  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4633  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4639  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4645  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4675  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4687  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4693  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4699  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4705  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4711  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4717  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4723  = 1'b1;
    // UUT.cpu.$auto$async2sync.\cc:116:execute$4753  = 1'b1;
    UUT.cpu.alu_out_q = 32'b00000000000000000000000000000000;
    UUT.cpu.alu_wait_2 = 1'b0;
    UUT.cpu.cached_ascii_instr = 64'b0000000000000000000000000000000000000000000000000000000000000000;
    UUT.cpu.cached_insn_imm = 32'b00000000000000000000000000000000;
    UUT.cpu.cached_insn_rd = 5'b00000;
    UUT.cpu.cached_insn_rs1 = 5'b00000;
    UUT.cpu.cached_insn_rs2 = 5'b00000;
    UUT.cpu.compressed_instr = 1'b1;
    UUT.cpu.count_cycle = 64'b0000000000000000000000000000000000000000000000000000000000000000;
    UUT.cpu.count_instr = 64'b0000000000000000000000000000000000000000000000000000000000000000;
    UUT.cpu.cpu_state = 8'b00000000;
    UUT.cpu.dbg_next = 1'b0;
    UUT.cpu.dbg_rs1val = 32'b00000000000000000000000000000000;
    UUT.cpu.dbg_rs1val_valid = 1'b0;
    UUT.cpu.dbg_rs2val = 32'b00000000000000000000000000000000;
    UUT.cpu.dbg_rs2val_valid = 1'b0;
    UUT.cpu.decoded_imm = 32'b00000000000000000000000000000000;
    UUT.cpu.decoded_imm_j = 32'b00000000000000000000000000000000;
    UUT.cpu.decoded_rd = 6'b100000;
    UUT.cpu.decoded_rs1 = 6'b010001;
    UUT.cpu.decoded_rs2 = 5'b00000;
    UUT.cpu.decoder_pseudo_trigger = 1'b0;
    UUT.cpu.decoder_pseudo_trigger_q = 1'b0;
    UUT.cpu.decoder_trigger = 1'b0;
    UUT.cpu.decoder_trigger_q = 1'b0;
    UUT.cpu.do_waitirq = 1'b0;
    UUT.cpu.eoi = 32'b00000000000000000000000000000000;
    UUT.cpu.genblk1.genblk1.pcpi_mul.instr_mul = 1'b0;
    UUT.cpu.genblk1.genblk1.pcpi_mul.instr_mulh = 1'b0;
    UUT.cpu.genblk1.genblk1.pcpi_mul.instr_mulhsu = 1'b0;
    UUT.cpu.genblk1.genblk1.pcpi_mul.instr_mulhu = 1'b0;
    UUT.cpu.genblk1.genblk1.pcpi_mul.mul_counter = 7'b0000000;
    UUT.cpu.genblk1.genblk1.pcpi_mul.mul_finish = 1'b0;
    UUT.cpu.genblk1.genblk1.pcpi_mul.mul_waiting = 1'b0;
    UUT.cpu.genblk1.genblk1.pcpi_mul.pcpi_rd = 32'b00000000000000000000000000000000;
    UUT.cpu.genblk1.genblk1.pcpi_mul.pcpi_ready = 1'b0;
    UUT.cpu.genblk1.genblk1.pcpi_mul.pcpi_wait = 1'b0;
    UUT.cpu.genblk1.genblk1.pcpi_mul.pcpi_wait_q = 1'b0;
    UUT.cpu.genblk1.genblk1.pcpi_mul.pcpi_wr = 1'b0;
    UUT.cpu.genblk1.genblk1.pcpi_mul.rd = 64'b0000000000000000000000000000000000000000000000000000000000000000;
    UUT.cpu.genblk1.genblk1.pcpi_mul.rdx = 64'b0000000000000000000000000000000000000000000000000000000000000000;
    UUT.cpu.genblk1.genblk1.pcpi_mul.rs1 = 64'b0000000000000000000000000000000000000000000000000000000000000000;
    UUT.cpu.genblk1.genblk1.pcpi_mul.rs2 = 64'b0000000000000000000000000000000000000000000000000000000000000000;
    UUT.cpu.genblk2.pcpi_div.dividend = 32'b00000000000000000000000000000000;
    UUT.cpu.genblk2.pcpi_div.divisor = 63'b100000000000000000000000000000000000000000000000000000000000000;
    UUT.cpu.genblk2.pcpi_div.instr_div = 1'b0;
    UUT.cpu.genblk2.pcpi_div.instr_divu = 1'b0;
    UUT.cpu.genblk2.pcpi_div.instr_rem = 1'b0;
    UUT.cpu.genblk2.pcpi_div.instr_remu = 1'b0;
    UUT.cpu.genblk2.pcpi_div.outsign = 1'b0;
    UUT.cpu.genblk2.pcpi_div.pcpi_rd = 32'b00000000000000000000000000000000;
    UUT.cpu.genblk2.pcpi_div.pcpi_ready = 1'b0;
    UUT.cpu.genblk2.pcpi_div.pcpi_wait = 1'b0;
    UUT.cpu.genblk2.pcpi_div.pcpi_wait_q = 1'b0;
    UUT.cpu.genblk2.pcpi_div.pcpi_wr = 1'b0;
    UUT.cpu.genblk2.pcpi_div.quotient = 32'b00000000000000000000000000000000;
    UUT.cpu.genblk2.pcpi_div.quotient_msk = 32'b00000000000000000000000000000000;
    UUT.cpu.genblk2.pcpi_div.running = 1'b0;
    UUT.cpu.instr_add = 1'b0;
    UUT.cpu.instr_addi = 1'b0;
    UUT.cpu.instr_and = 1'b0;
    UUT.cpu.instr_andi = 1'b0;
    UUT.cpu.instr_auipc = 1'b0;
    UUT.cpu.instr_beq = 1'b0;
    UUT.cpu.instr_bge = 1'b0;
    UUT.cpu.instr_bgeu = 1'b0;
    UUT.cpu.instr_blt = 1'b0;
    UUT.cpu.instr_bltu = 1'b0;
    UUT.cpu.instr_bne = 1'b0;
    UUT.cpu.instr_ecall_ebreak = 1'b0;
    UUT.cpu.instr_fence = 1'b0;
    UUT.cpu.instr_getq = 1'b0;
    UUT.cpu.instr_jal = 1'b0;
    UUT.cpu.instr_jalr = 1'b0;
    UUT.cpu.instr_lb = 1'b0;
    UUT.cpu.instr_lbu = 1'b0;
    UUT.cpu.instr_lh = 1'b0;
    UUT.cpu.instr_lhu = 1'b0;
    UUT.cpu.instr_lui = 1'b0;
    UUT.cpu.instr_lw = 1'b0;
    UUT.cpu.instr_maskirq = 1'b0;
    UUT.cpu.instr_or = 1'b0;
    UUT.cpu.instr_ori = 1'b0;
    UUT.cpu.instr_rdcycle = 1'b0;
    UUT.cpu.instr_rdcycleh = 1'b0;
    UUT.cpu.instr_rdinstr = 1'b0;
    UUT.cpu.instr_rdinstrh = 1'b0;
    UUT.cpu.instr_retirq = 1'b0;
    UUT.cpu.instr_sb = 1'b0;
    UUT.cpu.instr_setq = 1'b0;
    UUT.cpu.instr_sh = 1'b0;
    UUT.cpu.instr_sll = 1'b0;
    UUT.cpu.instr_slli = 1'b0;
    UUT.cpu.instr_slt = 1'b0;
    UUT.cpu.instr_slti = 1'b0;
    UUT.cpu.instr_sltiu = 1'b0;
    UUT.cpu.instr_sltu = 1'b0;
    UUT.cpu.instr_sra = 1'b0;
    UUT.cpu.instr_srai = 1'b0;
    UUT.cpu.instr_srl = 1'b0;
    UUT.cpu.instr_srli = 1'b0;
    UUT.cpu.instr_sub = 1'b0;
    UUT.cpu.instr_sw = 1'b0;
    UUT.cpu.instr_timer = 1'b0;
    UUT.cpu.instr_waitirq = 1'b1;
    UUT.cpu.instr_xor = 1'b0;
    UUT.cpu.instr_xori = 1'b0;
    UUT.cpu.irq_active = 1'b0;
    UUT.cpu.irq_delay = 1'b0;
    UUT.cpu.irq_mask = 32'b00000000000000000000000000000000;
    UUT.cpu.irq_pending = 32'b00000000000000000000000000000000;
    UUT.cpu.irq_state = 2'b00;
    UUT.cpu.is_alu_reg_imm = 1'b0;
    UUT.cpu.is_alu_reg_reg = 1'b0;
    UUT.cpu.is_beq_bne_blt_bge_bltu_bgeu = 1'b0;
    UUT.cpu.is_compare = 1'b0;
    UUT.cpu.is_jalr_addi_slti_sltiu_xori_ori_andi = 1'b0;
    UUT.cpu.is_lb_lh_lw_lbu_lhu = 1'b0;
    UUT.cpu.is_lbu_lhu_lw = 1'b0;
    UUT.cpu.is_lui_auipc_jal = 1'b0;
    UUT.cpu.is_lui_auipc_jal_jalr_addi_add_sub = 1'b0;
    UUT.cpu.is_sb_sh_sw = 1'b0;
    UUT.cpu.is_sll_srl_sra = 1'b0;
    UUT.cpu.is_slli_srli_srai = 1'b0;
    UUT.cpu.is_slti_blt_slt = 1'b0;
    UUT.cpu.is_sltiu_bltu_sltu = 1'b0;
    UUT.cpu.last_mem_nowait = 4'b1000;
    UUT.cpu.latched_branch = 1'b0;
    UUT.cpu.latched_compr = 1'b0;
    UUT.cpu.latched_is_lb = 1'b0;
    UUT.cpu.latched_is_lh = 1'b0;
    UUT.cpu.latched_is_lu = 1'b0;
    UUT.cpu.latched_rd = 6'b000000;
    UUT.cpu.latched_stalu = 1'b0;
    UUT.cpu.latched_store = 1'b0;
    UUT.cpu.mem_addr = 32'b00000000000000000000000000000000;
    UUT.cpu.mem_do_prefetch = 1'b0;
    UUT.cpu.mem_do_rdata = 1'b0;
    UUT.cpu.mem_do_rinst = 1'b0;
    UUT.cpu.mem_do_wdata = 1'b0;
    UUT.cpu.mem_instr = 1'b0;
    UUT.cpu.mem_la_secondword = 1'b0;
    UUT.cpu.mem_rdata_q = 32'b00000000000000000000000000000000;
    UUT.cpu.mem_state = 2'b00;
    UUT.cpu.mem_valid = 1'b0;
    UUT.cpu.mem_wdata = 32'b00000000000000000000000000000000;
    UUT.cpu.mem_wordsize = 2'b00;
    UUT.cpu.mem_wstrb = 4'b0000;
    UUT.cpu.pcpi_insn = 32'b00000000000000000000000000000000;
    UUT.cpu.pcpi_timeout = 1'b0;
    UUT.cpu.pcpi_timeout_counter = 4'b0000;
    UUT.cpu.pcpi_valid = 1'b0;
    UUT.cpu.q_ascii_instr = 64'b0000000000000000000000000000000000000000000000000000000000000000;
    UUT.cpu.q_insn_imm = 32'b00000000000000000000000000000000;
    UUT.cpu.q_insn_rd = 5'b00000;
    UUT.cpu.q_insn_rs1 = 5'b00000;
    UUT.cpu.q_insn_rs2 = 5'b00000;
    UUT.cpu.reg_next_pc = 32'b00000000000000000000000000000000;
    UUT.cpu.reg_op1 = 32'b00000000000000000000000000000000;
    UUT.cpu.reg_op2 = 32'b01000000000000000000000000000000;
    UUT.cpu.reg_out = 32'b00000000000000000000000000000000;
    UUT.cpu.reg_pc = 32'b00000000000000000000000000000000;
    UUT.cpu.reg_sh = 5'b00000;
    UUT.cpu.timer = 32'b00000000000000000000000000000000;
    UUT.cpu.trace_data = 36'b000000000000000000000000000000000000;
    UUT.cpu.trace_valid = 1'b0;
    UUT.cpu.trap = 1'b0;
    UUT.resetn = 1'b0;
    UUT.cpu.cpuregs.regs[5'b01110] = 32'b00000000000000001111000000000000;
    UUT.cpu.cpuregs.regs[5'b11111] = 32'b00000000000000001111000000000010;
    UUT.cpu.cpuregs.regs[5'b11000] = 32'b11011111111111111111111111111111;
    UUT.cpu.cpuregs.regs[5'b11010] = 32'b00000000000000000000000000000000;
    UUT.cpu.cpuregs.regs[5'b01111] = 32'b11111111111111111111111111111010;

    // state 0
    PI_pcpi_wait = 1'b0;
    PI_irq = 32'b00000000000000000000000000000000;
    PI_mem_ready = 1'b0;
    PI_mem_rdata = 32'b00000000000000000000000000000000;
    PI_pcpi_wr = 1'b0;
    PI_pcpi_rd = 32'b00000000000000000000000000000000;
    PI_pcpi_ready = 1'b0;
  end
  always @(posedge clock) begin
    // state 1
    if (cycle == 0) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000000;
      PI_mem_ready <= 1'b0;
      PI_mem_rdata <= 32'b00000000000000000000000000000000;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    // state 2
    if (cycle == 1) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000000;
      PI_mem_ready <= 1'b0;
      PI_mem_rdata <= 32'b00000000000000000000000000000000;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    // state 3
    if (cycle == 2) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000000;
      PI_mem_ready <= 1'b1;
      PI_mem_rdata <= 32'b00000110010100111000000000001011;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    // state 4
    if (cycle == 3) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000000;
      PI_mem_ready <= 1'b0;
      PI_mem_rdata <= 32'b00000110001000001000000000100011;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    // state 5
    if (cycle == 4) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b10000000000000000000000000000000;
      PI_mem_ready <= 1'b0;
      PI_mem_rdata <= 32'b00000110000000000000000000100011;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b1;
    end

    // state 6
    if (cycle == 5) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000000;
      PI_mem_ready <= 1'b0;
      PI_mem_rdata <= 32'b00001001001010111000000000001011;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    // state 7
    if (cycle == 6) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b10100000000000000000000000000000;
      PI_mem_ready <= 1'b1;
      PI_mem_rdata <= 32'b00000000000000000111000000110011;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    // state 8
    if (cycle == 7) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000000;
      PI_mem_ready <= 1'b1;
      PI_mem_rdata <= 32'b00000110000010110010000000000011;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    // state 9
    if (cycle == 8) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000100;
      PI_mem_ready <= 1'b1;
      PI_mem_rdata <= 32'b00000110001010110000000000000011;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    // state 10
    if (cycle == 9) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00011100000000000000000000000001;
      PI_mem_ready <= 1'b1;
      PI_mem_rdata <= 32'b00001000001000000010000100100011;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b1;
    end

    // state 11
    if (cycle == 10) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000001000000;
      PI_mem_ready <= 1'b1;
      PI_mem_rdata <= 32'b00000100000010000010000000100011;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b1;
    end

    // state 12
    if (cycle == 11) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000000;
      PI_mem_ready <= 1'b1;
      PI_mem_rdata <= 32'b00000000000000000000000000000000;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b1;
    end

    // state 13
    if (cycle == 12) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000000;
      PI_mem_ready <= 1'b1;
      PI_mem_rdata <= 32'b00000000000000000000000000000000;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    // state 14
    if (cycle == 13) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000000;
      PI_mem_ready <= 1'b1;
      PI_mem_rdata <= 32'b00000000000000000000000000000000;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    // state 15
    if (cycle == 14) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000000;
      PI_mem_ready <= 1'b0;
      PI_mem_rdata <= 32'b00000000000000000000000000000000;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    // state 16
    if (cycle == 15) begin
      PI_pcpi_wait <= 1'b0;
      PI_irq <= 32'b00000000000000000000000000000000;
      PI_mem_ready <= 1'b0;
      PI_mem_rdata <= 32'b00000000000000000000000000000000;
      PI_pcpi_wr <= 1'b0;
      PI_pcpi_rd <= 32'b00000000000000000000000000000000;
      PI_pcpi_ready <= 1'b0;
    end

    genclock <= cycle < 16;
    cycle <= cycle + 1;
  end
endmodule
