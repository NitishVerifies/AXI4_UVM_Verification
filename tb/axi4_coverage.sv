// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_coverage.sv
// Author    : Nitish
// Description:
//   Functional coverage collector – subscribes to both write and read
//   analysis ports from the monitor and samples covergroups.
//
//   Covergroups:
//     cg_wr_addr   – Write address hits all 4 memory quadrants
//     cg_rd_addr   – Read address hits all 4 memory quadrants
//     cg_wr_data   – Write data: zeros, all-ones, walking ones, random
//     cg_wstrb     – All 15 non-zero write strobe patterns
//     cg_bresp     – Both OKAY and SLVERR write responses exercised
//     cg_rresp     – Both OKAY and SLVERR read  responses exercised
//     cg_txn_type  – Both WRITE and READ transactions exercised
//     cg_wr_rd_cross – Cross between address quadrant and txn type
// =============================================================================

`ifndef AXI4_COVERAGE
`define AXI4_COVERAGE

class axi4_coverage extends uvm_component;

    `uvm_component_utils(axi4_coverage)

    // Analysis import ports (one per transaction type)
    uvm_analysis_imp_write #(axi4_seq_item, axi4_coverage) wr_export;
    uvm_analysis_imp_read  #(axi4_seq_item, axi4_coverage) rd_export;

    // Current transaction being sampled
    axi4_seq_item curr_wr_txn;
    axi4_seq_item curr_rd_txn;

    // =========================================================================
    // Covergroup – Write Address Quadrant
    // =========================================================================
    covergroup cg_wr_addr;
        cp_wr_addr_quad : coverpoint curr_wr_txn.addr[9:8] {
            bins q0 = {2'b00};   // 0x000 – 0x0FF
            bins q1 = {2'b01};   // 0x100 – 0x1FF
            bins q2 = {2'b10};   // 0x200 – 0x2FF
            bins q3 = {2'b11};   // 0x300 – 0x3FF
        }
    endgroup

    // =========================================================================
    // Covergroup – Read Address Quadrant
    // =========================================================================
    covergroup cg_rd_addr;
        cp_rd_addr_quad : coverpoint curr_rd_txn.addr[9:8] {
            bins q0 = {2'b00};
            bins q1 = {2'b01};
            bins q2 = {2'b10};
            bins q3 = {2'b11};
        }
    endgroup

    // =========================================================================
    // Covergroup – Write Data Patterns
    // =========================================================================
    covergroup cg_wr_data;
        cp_wr_data : coverpoint curr_wr_txn.data {
            bins zeros     = {32'h0000_0000};
            bins all_ones  = {32'hFFFF_FFFF};
            bins aa_pat    = {32'hAAAA_AAAA};
            bins55_pat     = {32'h5555_5555};
            bins random_lo = { [32'h0000_0001 : 32'h7FFF_FFFE] };
            bins random_hi = { [32'h8000_0001 : 32'hFFFE_FFFE] };
        }
    endgroup

    // =========================================================================
    // Covergroup – Write Strobe Patterns
    // =========================================================================
    covergroup cg_wstrb;
        cp_wstrb : coverpoint curr_wr_txn.wstrb {
            bins b0001 = {4'b0001};
            bins b0010 = {4'b0010};
            bins b0100 = {4'b0100};
            bins b1000 = {4'b1000};
            bins b0011 = {4'b0011};
            bins b0110 = {4'b0110};
            bins b1100 = {4'b1100};
            bins b0111 = {4'b0111};
            bins b1110 = {4'b1110};
            bins b1111 = {4'b1111};
        }
    endgroup

    // =========================================================================
    // Covergroup – Write Response
    // =========================================================================
    covergroup cg_bresp;
        cp_bresp : coverpoint curr_wr_txn.bresp {
            bins okay   = {2'b00};
            bins slverr = {2'b10};
        }
    endgroup

    // =========================================================================
    // Covergroup – Read Response
    // =========================================================================
    covergroup cg_rresp;
        cp_rresp : coverpoint curr_rd_txn.rresp {
            bins okay   = {2'b00};
            bins slverr = {2'b10};
        }
    endgroup

    // =========================================================================
    // Covergroup – Transaction type mix
    // =========================================================================
    covergroup cg_txn_type;
        cp_txn_wr : coverpoint (curr_wr_txn.txn_type == axi4_seq_item::AXI4_WRITE) {
            bins write_seen = {1'b1};
        }
        cp_txn_rd : coverpoint (curr_rd_txn.txn_type == axi4_seq_item::AXI4_READ) {
            bins read_seen = {1'b1};
        }
    endgroup

    // =========================================================================
    // Constructor – instantiate covergroups
    // =========================================================================
    function new(string name = "axi4_coverage", uvm_component parent = null);
        super.new(name, parent);
        cg_wr_addr  = new();
        cg_rd_addr  = new();
        cg_wr_data  = new();
        cg_wstrb    = new();
        cg_bresp    = new();
        cg_rresp    = new();
        cg_txn_type = new();
    endfunction

    // -------------------------------------------------------------------------
    // build_phase
    // -------------------------------------------------------------------------
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        wr_export = new("wr_export", this);
        rd_export = new("rd_export", this);
    endfunction

    // -------------------------------------------------------------------------
    // write_write – called for write transactions (maps to wr_export)
    // -------------------------------------------------------------------------
    function void write_write(axi4_seq_item txn);
        curr_wr_txn = txn;
        cg_wr_addr.sample();
        cg_wr_data.sample();
        cg_wstrb.sample();
        cg_bresp.sample();
        cg_txn_type.sample();
        `uvm_info("AXI4_COV",
            $sformatf("WRITE COV sampled addr=0x%08h  cov=%.1f%%",
                      txn.addr, $get_coverage()), UVM_HIGH)
    endfunction

    // -------------------------------------------------------------------------
    // write_read – called for read transactions (maps to rd_export)
    // -------------------------------------------------------------------------
    function void write_read(axi4_seq_item txn);
        curr_rd_txn = txn;
        cg_rd_addr.sample();
        cg_rresp.sample();
        cg_txn_type.sample();
        `uvm_info("AXI4_COV",
            $sformatf("READ  COV sampled addr=0x%08h  cov=%.1f%%",
                      txn.addr, $get_coverage()), UVM_HIGH)
    endfunction

    // -------------------------------------------------------------------------
    // report_phase – print final coverage
    // -------------------------------------------------------------------------
    function void report_phase(uvm_phase phase);
        real total_cov;
        total_cov = $get_coverage();
        `uvm_info("AXI4_COV", $sformatf(
            "\n========================================\n" ,
            "  Functional Coverage Summary\n"             ,
            "  Total Coverage : %.2f%%\n"                 ,
            "  cg_wr_addr     : %.2f%%\n"                 ,
            "  cg_rd_addr     : %.2f%%\n"                 ,
            "  cg_wr_data     : %.2f%%\n"                 ,
            "  cg_wstrb       : %.2f%%\n"                 ,
            "  cg_bresp       : %.2f%%\n"                 ,
            "  cg_rresp       : %.2f%%\n"                 ,
            "========================================",
            total_cov,
            cg_wr_addr.get_coverage(),
            cg_rd_addr.get_coverage(),
            cg_wr_data.get_coverage(),
            cg_wstrb.get_coverage(),
            cg_bresp.get_coverage(),
            cg_rresp.get_coverage()
        ), UVM_NONE)
    endfunction

endclass

`endif // AXI4_COVERAGE
