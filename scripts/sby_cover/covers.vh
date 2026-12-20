// Cover points for the branch/expr points that Verilator simulation never hit.
// Included inside module picorv32 by gen.py (picorv32.v itself is not modified).
// Names carry the picorv32.v line number of the uncovered point.

	wire        cv_dec  = resetn && mem_do_rinst && mem_done;
	wire        cv_rvc  = COMPRESSED_ISA && cv_dec && mem_rdata_latched[1:0] != 2'b11;
	wire [15:0] cv_c    = mem_rdata_latched[15:0];
	wire        cv_irq_take = (decoder_trigger && !irq_active && !irq_delay && |(irq_pending & ~irq_mask)) || |irq_state;
	wire        cv_ebreak_ld = cpu_state == cpu_state_ld_rs1 && instr_trap && CATCH_ILLINSN &&
	                           (WITH_PCPI ? (ENABLE_REGS_DUALPORT && !pcpi_int_ready && (pcpi_timeout || instr_ecall_ebreak))
	                                      : 1'b1);
	wire        cv_misal_i = CATCH_MISALIGN && resetn && mem_do_rinst && (COMPRESSED_ISA ? reg_pc[0] : |reg_pc[1:0]);
	wire        cv_misal_d = CATCH_MISALIGN && resetn && (mem_do_rdata || mem_do_wdata) &&
	                         ((mem_wordsize == 0 && reg_op1[1:0] != 0) || (mem_wordsize == 1 && reg_op1[0] != 0));

	always @(posedge clk) begin
		// ---- memory look-ahead (expr, line 412) ----
		L412_secondword_no_req:   cover (resetn && COMPRESSED_ISA && mem_la_secondword && !(mem_do_rinst || mem_do_prefetch || mem_do_rdata));
		L412_prefetched_and_2nd:  cover (resetn && mem_la_use_prefetched_high_word && mem_la_secondword);
		L412_state1_and_2nd:      cover (resetn && mem_state[1] && mem_la_secondword);
		L412_prefetched_no_rvc:   cover (resetn && mem_la_use_prefetched_high_word && !COMPRESSED_ISA);

		// ---- RVC decoder (lines 938-1028) ----
		L938_addi4spn_imm_b3:     cover (cv_rvc && cv_c[1:0] == 2'b00 && cv_c[15:13] == 3'b000 && cv_c[8]);
		L938_addi4spn_imm_b4:     cover (cv_rvc && cv_c[1:0] == 2'b00 && cv_c[15:13] == 3'b000 && cv_c[9]);
		L938_addi4spn_imm_b5:     cover (cv_rvc && cv_c[1:0] == 2'b00 && cv_c[15:13] == 3'b000 && cv_c[10]);
		L971_lui_reserved_zero:   cover (cv_rvc && cv_c[1:0] == 2'b01 && cv_c[15:13] == 3'b011 && !cv_c[12] && cv_c[6:2] == 0);
		L971_lui_imm_b4:          cover (cv_rvc && cv_c[1:0] == 2'b01 && cv_c[15:13] == 3'b011 && cv_c[6]);
		L984_srli_bit12_set:      cover (cv_rvc && cv_c[1:0] == 2'b01 && cv_c[15:13] == 3'b100 && !cv_c[11] && cv_c[12]);
		L1020_slli_bit12_set:     cover (cv_rvc && cv_c[1:0] == 2'b10 && cv_c[15:13] == 3'b000 && cv_c[12]);
		L1028_lwsp_rd_b2:         cover (cv_rvc && cv_c[1:0] == 2'b10 && cv_c[15:13] == 3'b010 && cv_c[9]);
		L1028_lwsp_rd_b4:         cover (cv_rvc && cv_c[1:0] == 2'b10 && cv_c[15:13] == 3'b010 && cv_c[11]);

		// ---- counter CSR aliases (lines 1112/1114: rdtime, rdtimeh) ----
		L1112_rdtime:             cover (resetn && ENABLE_COUNTERS && mem_rdata_q[6:0] == 7'h73 && mem_rdata_q[31:12] == 20'hc0102);
		L1114_rdtimeh:            cover (resetn && ENABLE_COUNTERS && ENABLE_COUNTERS64 && mem_rdata_q[6:0] == 7'h73 && mem_rdata_q[31:12] == 20'hc8102);

		// ---- register read of x0 (lines 1384/1393) ----
		L1384_dualport_rs1_x0:    cover (resetn && ENABLE_REGS_DUALPORT && decoded_rs1 == 0);
		L1393_singleport_rs_x0:   cover (resetn && !ENABLE_REGS_DUALPORT && (cpu_state == cpu_state_ld_rs2 ? decoded_rs2 : decoded_rs1) == 0);

		// ---- IRQ entry without q-registers (lines 1575/1578) ----
		L1578_irqstate0_noq:      cover (resetn && cpu_state == cpu_state_fetch && ENABLE_IRQ && !ENABLE_IRQ_QREGS && cv_irq_take && !irq_state[0]);
		L1578_irqstate1_noq:      cover (resetn && cpu_state == cpu_state_fetch && ENABLE_IRQ && !ENABLE_IRQ_QREGS && cv_irq_take &&  irq_state[0]);
		L1584_waitirq_compressed: cover (resetn && cpu_state == cpu_state_fetch && ENABLE_IRQ && (decoder_trigger || do_waitirq) && instr_waitirq && irq_pending && compressed_instr);

		// ---- ebreak / illegal instruction (lines 1637-1651, 1809-1812) ----
		L1640_ebreak_irq_taken:   cover (resetn && cv_ebreak_ld && ENABLE_IRQ && !irq_mask[irq_ebreak] && !irq_active);
		L1640_ebreak_irq_active:  cover (resetn && cv_ebreak_ld && ENABLE_IRQ && !irq_mask[irq_ebreak] &&  irq_active);
		L1640_ebreak_irq_masked:  cover (resetn && cv_ebreak_ld && ENABLE_IRQ &&  irq_mask[irq_ebreak]);
		L1640_ebreak_trap_noirq:  cover (resetn && cv_ebreak_ld && !ENABLE_IRQ);
		L1651_ebreak_nopcpi_irq:  cover (resetn && cpu_state == cpu_state_ld_rs1 && instr_trap && !WITH_PCPI && ENABLE_IRQ && !irq_mask[irq_ebreak] && !irq_active);
		L1651_ebreak_nopcpi_act:  cover (resetn && cpu_state == cpu_state_ld_rs1 && instr_trap && !WITH_PCPI && ENABLE_IRQ && irq_active);
		L1637_unsupported_noill:  cover (resetn && cpu_state == cpu_state_ld_rs1 && instr_trap && WITH_PCPI && !CATCH_ILLINSN);

		// ---- retirq without CATCH_MISALIGN (line 1705) ----
		L1705_retirq_nomisalign:  cover (resetn && cpu_state == cpu_state_ld_rs1 && ENABLE_IRQ && instr_retirq && !CATCH_MISALIGN);

		// ---- two-cycle ALU / compare (lines 1777-1828) ----
		L1778_alu_wait_2:         cover (resetn && alu_wait_2);
		L1778_cmp_only_wait:      cover (resetn && alu_wait && !alu_wait_2 && TWO_CYCLE_COMPARE && !TWO_CYCLE_ALU);
		L1827_plain_exec:         cover (resetn && cpu_state == cpu_state_exec && !TWO_CYCLE_ALU && !TWO_CYCLE_COMPARE);

		// ---- misaligned access -> bus-error IRQ (lines 1957-1972) ----
		L1957_misal_data_irq:     cover (cv_misal_d && ENABLE_IRQ && !irq_mask[irq_buserror] && !irq_active);
		L1957_misal_data_active:  cover (cv_misal_d && ENABLE_IRQ && irq_active);
		L1972_misal_insn_irq:     cover (cv_misal_i && ENABLE_IRQ && !irq_mask[irq_buserror] && !irq_active);
		L1972_misal_insn_active:  cover (cv_misal_i && ENABLE_IRQ && irq_active);
		L1972_misal_insn_masked:  cover (cv_misal_i && ENABLE_IRQ && irq_mask[irq_buserror]);
		L1970_misal_insn_trap:    cover (cv_misal_i && !(ENABLE_IRQ && !irq_mask[irq_buserror] && !irq_active));

		// ---- no CATCH_MISALIGN pc clearing (line 1998) ----
		L1998_nomisalign_rvc:     cover (resetn && !CATCH_MISALIGN && COMPRESSED_ISA && cpu_state == cpu_state_fetch);
	end
