// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_scoreboard.sv
// Author    : Nitish
// Description:
//   UVM scoreboard that acts as a behavioural reference model for the DUT.
//
//   Mechanism:
//     1. Subscribes to the monitor's write analysis port (ap_write).
//        - On each write, updates a local associative-array shadow memory,
//          applying byte strobes correctly.
//        - Checks bresp: expects OKAY for in-range, SLVERR for out-of-range.
//     2. Subscribes to the monitor's read analysis port (ap_read).
//        - Compares rdata to the shadow memory entry.
//        - Checks rresp for correctness.
//     3. Maintains pass/fail counters reported in check_phase.
// =============================================================================

`ifndef AXI4_SCOREBOARD
`define AXI4_SCOREBOARD

class axi4_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(axi4_scoreboard)

    // ---- Analysis FIFOs (one per transaction type) ----
    uvm_tlm_analysis_fifo #(axi4_seq_item) wr_fifo;
    uvm_tlm_analysis_fifo #(axi4_seq_item) rd_fifo;

    // ---- Shadow memory: word_address → 32-bit data ----
    logic [31:0] shadow_mem [logic [29:0]];   // 30-bit word address key

    // ---- Statistics ----
    int unsigned pass_cnt = 0;
    int unsigned fail_cnt = 0;

    // ---- AXI memory boundary (256 words) ----
    localparam int MEM_DEPTH = 256;

    function new(string name = "axi4_scoreboard", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // -------------------------------------------------------------------------
    // build_phase
    // -------------------------------------------------------------------------
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        wr_fifo = new("wr_fifo", this);
        rd_fifo = new("rd_fifo", this);
    endfunction

    // -------------------------------------------------------------------------
    // run_phase – concurrent write and read checkers
    // -------------------------------------------------------------------------
    task run_phase(uvm_phase phase);
        fork
            check_writes();
            check_reads();
        join
    endtask

    // -------------------------------------------------------------------------
    // check_writes
    // -------------------------------------------------------------------------
    task check_writes();
        axi4_seq_item txn;
        logic [29:0] word_addr;
        logic [1:0]  exp_resp;
        forever begin
            wr_fifo.get(txn);
            word_addr = txn.addr[31:2];
            exp_resp  = (word_addr >= MEM_DEPTH) ? 2'b10 : 2'b00;  // SLVERR or OKAY

            // --- Check BRESP ---
            if (txn.bresp !== exp_resp) begin
                `uvm_error("AXI4_SB",
                    $sformatf("WRITE RESP MISMATCH  addr=0x%08h  exp_bresp=%02b  got_bresp=%02b",
                              txn.addr, exp_resp, txn.bresp))
                fail_cnt++;
            end else begin
                `uvm_info("AXI4_SB",
                    $sformatf("WRITE RESP OK  addr=0x%08h  bresp=%02b",
                              txn.addr, txn.bresp), UVM_HIGH)
                pass_cnt++;
            end

            // --- Update shadow memory (apply byte strobes) ---
            if (exp_resp == 2'b00) begin
                if (!shadow_mem.exists(word_addr))
                    shadow_mem[word_addr] = 32'h0000_0000;
                for (int b = 0; b < 4; b++) begin
                    if (txn.wstrb[b])
                        shadow_mem[word_addr][b*8+:8] = txn.data[b*8+:8];
                end
                `uvm_info("AXI4_SB",
                    $sformatf("SHADOW WR  addr=0x%08h  data=0x%08h  strb=4'b%04b",
                              txn.addr, shadow_mem[word_addr], txn.wstrb), UVM_HIGH)
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // check_reads
    // -------------------------------------------------------------------------
    task check_reads();
        axi4_seq_item txn;
        logic [29:0] word_addr;
        logic [31:0] exp_data;
        logic [1:0]  exp_resp;
        forever begin
            rd_fifo.get(txn);
            word_addr = txn.addr[31:2];
            exp_resp  = (word_addr >= MEM_DEPTH) ? 2'b10 : 2'b00;

            // --- Check RRESP ---
            if (txn.rresp !== exp_resp) begin
                `uvm_error("AXI4_SB",
                    $sformatf("READ RESP MISMATCH  addr=0x%08h  exp_rresp=%02b  got_rresp=%02b",
                              txn.addr, exp_resp, txn.rresp))
                fail_cnt++;
            end

            // --- Check RDATA for in-range addresses ---
            if (exp_resp == 2'b00) begin
                if (shadow_mem.exists(word_addr)) begin
                    exp_data = shadow_mem[word_addr];
                end else begin
                    // Memory location never written – expect 'x' or 0;
                    // we skip data check for unwritten locations
                    `uvm_info("AXI4_SB",
                        $sformatf("READ from un-initialised addr=0x%08h  rdata=0x%08h (skip)",
                                  txn.addr, txn.rdata), UVM_MEDIUM)
                    pass_cnt++;
                    continue;
                end

                if (txn.rdata !== exp_data) begin
                    `uvm_error("AXI4_SB",
                        $sformatf("READ DATA MISMATCH  addr=0x%08h  exp=0x%08h  got=0x%08h",
                                  txn.addr, exp_data, txn.rdata))
                    fail_cnt++;
                end else begin
                    `uvm_info("AXI4_SB",
                        $sformatf("READ DATA OK  addr=0x%08h  data=0x%08h",
                                  txn.addr, txn.rdata), UVM_HIGH)
                    pass_cnt++;
                end
            end else begin
                // Out-of-range: DUT should return DEAD_BEEF (don't care about exact value)
                pass_cnt++;
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // check_phase – final pass/fail summary
    // -------------------------------------------------------------------------
    function void check_phase(uvm_phase phase);
        super.check_phase(phase);
        `uvm_info("AXI4_SB", $sformatf(
            "\n====================================================\n"  ,
            "  AXI4-Lite Scoreboard Final Report\n"                     ,
            "  PASS : %0d\n"                                            ,
            "  FAIL : %0d\n"                                            ,
            "====================================================",
            pass_cnt, fail_cnt), UVM_NONE)
        if (fail_cnt > 0)
            `uvm_error("AXI4_SB", $sformatf("%0d transactions FAILED", fail_cnt))
        else
            `uvm_info("AXI4_SB", "*** ALL TRANSACTIONS PASSED ***", UVM_NONE)
    endfunction

endclass

`endif // AXI4_SCOREBOARD
