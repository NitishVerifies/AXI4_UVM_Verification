// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_sequences.sv
// Author    : Nitish
// Description:
//   Library of UVM sequences for AXI4-Lite verification.
//   Sequences defined:
//     1. axi4_base_seq         – Base class (all other sequences extend this)
//     2. axi4_single_write_seq – One targeted write transaction
//     3. axi4_single_read_seq  – One targeted read transaction
//     4. axi4_write_seq        – Burst of N random writes
//     5. axi4_read_seq         – Burst of N random reads
//     6. axi4_rw_seq           – Interleaved random reads & writes
//     7. axi4_stress_seq       – High-count fully-random traffic
//     8. axi4_error_seq        – Out-of-range addresses → expects SLVERR
//     9. axi4_wr_rd_check_seq  – Write then read back same address, checks match
// =============================================================================

`ifndef AXI4_SEQUENCES
`define AXI4_SEQUENCES

// =============================================================================
// 1. Base Sequence
// =============================================================================
class axi4_base_seq extends uvm_sequence #(axi4_seq_item);

    `uvm_object_utils(axi4_base_seq)

    function new(string name = "axi4_base_seq");
        super.new(name);
    endfunction

    task body();
        // Base class body – override in derived sequences
    endtask

endclass


// =============================================================================
// 2. Single Write Sequence – configurable address & data
// =============================================================================
class axi4_single_write_seq extends axi4_base_seq;

    `uvm_object_utils(axi4_single_write_seq)

    logic [31:0] wr_addr = 32'h0000_0010;
    logic [31:0] wr_data = 32'hA5A5_A5A5;
    logic [3:0]  wr_strb = 4'b1111;

    function new(string name = "axi4_single_write_seq");
        super.new(name);
    endfunction

    task body();
        axi4_seq_item txn;
        txn = axi4_seq_item::type_id::create("txn");
        start_item(txn);
        if (!txn.randomize() with {
            txn_type == axi4_seq_item::AXI4_WRITE;
            addr     == wr_addr;
            data     == wr_data;
            wstrb    == wr_strb;
        }) `uvm_fatal("AXI4_SINGLE_WR_SEQ", "Randomization failed")
        finish_item(txn);
        `uvm_info("AXI4_SINGLE_WR_SEQ", txn.convert2string(), UVM_MEDIUM)
    endtask

endclass


// =============================================================================
// 3. Single Read Sequence – configurable address
// =============================================================================
class axi4_single_read_seq extends axi4_base_seq;

    `uvm_object_utils(axi4_single_read_seq)

    logic [31:0] rd_addr = 32'h0000_0010;

    function new(string name = "axi4_single_read_seq");
        super.new(name);
    endfunction

    task body();
        axi4_seq_item txn;
        txn = axi4_seq_item::type_id::create("txn");
        start_item(txn);
        if (!txn.randomize() with {
            txn_type == axi4_seq_item::AXI4_READ;
            addr     == rd_addr;
        }) `uvm_fatal("AXI4_SINGLE_RD_SEQ", "Randomization failed")
        finish_item(txn);
        `uvm_info("AXI4_SINGLE_RD_SEQ", txn.convert2string(), UVM_MEDIUM)
    endtask

endclass


// =============================================================================
// 4. Write Burst Sequence – N random write transactions
// =============================================================================
class axi4_write_seq extends axi4_base_seq;

    `uvm_object_utils(axi4_write_seq)

    int unsigned num_txns = 20;

    function new(string name = "axi4_write_seq");
        super.new(name);
    endfunction

    task body();
        axi4_seq_item txn;
        repeat (num_txns) begin
            txn = axi4_seq_item::type_id::create("txn");
            start_item(txn);
            if (!txn.randomize() with {
                txn_type == axi4_seq_item::AXI4_WRITE;
            }) `uvm_fatal("AXI4_WRITE_SEQ", "Randomization failed")
            finish_item(txn);
            `uvm_info("AXI4_WRITE_SEQ", txn.convert2string(), UVM_HIGH)
        end
        `uvm_info("AXI4_WRITE_SEQ", $sformatf("Completed %0d write txns", num_txns), UVM_MEDIUM)
    endtask

endclass


// =============================================================================
// 5. Read Burst Sequence – N random read transactions
// =============================================================================
class axi4_read_seq extends axi4_base_seq;

    `uvm_object_utils(axi4_read_seq)

    int unsigned num_txns = 20;

    function new(string name = "axi4_read_seq");
        super.new(name);
    endfunction

    task body();
        axi4_seq_item txn;
        repeat (num_txns) begin
            txn = axi4_seq_item::type_id::create("txn");
            start_item(txn);
            if (!txn.randomize() with {
                txn_type == axi4_seq_item::AXI4_READ;
            }) `uvm_fatal("AXI4_READ_SEQ", "Randomization failed")
            finish_item(txn);
            `uvm_info("AXI4_READ_SEQ", txn.convert2string(), UVM_HIGH)
        end
        `uvm_info("AXI4_READ_SEQ", $sformatf("Completed %0d read txns", num_txns), UVM_MEDIUM)
    endtask

endclass


// =============================================================================
// 6. Read-Write Interleaved Sequence
// =============================================================================
class axi4_rw_seq extends axi4_base_seq;

    `uvm_object_utils(axi4_rw_seq)

    int unsigned num_txns = 40;

    function new(string name = "axi4_rw_seq");
        super.new(name);
    endfunction

    task body();
        axi4_seq_item txn;
        repeat (num_txns) begin
            txn = axi4_seq_item::type_id::create("txn");
            start_item(txn);
            if (!txn.randomize())
                `uvm_fatal("AXI4_RW_SEQ", "Randomization failed")
            finish_item(txn);
            `uvm_info("AXI4_RW_SEQ", txn.convert2string(), UVM_HIGH)
        end
        `uvm_info("AXI4_RW_SEQ", $sformatf("Completed %0d RW txns", num_txns), UVM_MEDIUM)
    endtask

endclass


// =============================================================================
// 7. Stress Sequence – high-count, fully random traffic
// =============================================================================
class axi4_stress_seq extends axi4_base_seq;

    `uvm_object_utils(axi4_stress_seq)

    int unsigned num_txns = 200;

    function new(string name = "axi4_stress_seq");
        super.new(name);
    endfunction

    task body();
        axi4_seq_item txn;
        `uvm_info("AXI4_STRESS_SEQ", $sformatf("Starting stress test: %0d transactions", num_txns), UVM_MEDIUM)
        repeat (num_txns) begin
            txn = axi4_seq_item::type_id::create("txn");
            start_item(txn);
            if (!txn.randomize())
                `uvm_fatal("AXI4_STRESS_SEQ", "Randomization failed")
            finish_item(txn);
        end
        `uvm_info("AXI4_STRESS_SEQ", "Stress test complete", UVM_MEDIUM)
    endtask

endclass


// =============================================================================
// 8. Error Address Sequence – targets out-of-range addresses (expects SLVERR)
// =============================================================================
class axi4_error_seq extends axi4_base_seq;

    `uvm_object_utils(axi4_error_seq)

    int unsigned num_txns = 10;

    function new(string name = "axi4_error_seq");
        super.new(name);
    endfunction

    task body();
        axi4_seq_item txn;
        `uvm_info("AXI4_ERROR_SEQ", "Starting error address sequence", UVM_MEDIUM)
        repeat (num_txns) begin
            txn = axi4_seq_item::type_id::create("txn");
            start_item(txn);
            // Override address constraint: pick out-of-range address
            if (!txn.randomize() with {
                addr inside { [32'h0000_0400 : 32'h0000_FFFC] };
                addr[1:0] == 2'b00;
            }) `uvm_fatal("AXI4_ERROR_SEQ", "Randomization failed")
            finish_item(txn);
            `uvm_info("AXI4_ERROR_SEQ", txn.convert2string(), UVM_MEDIUM)
        end
    endtask

endclass


// =============================================================================
// 9. Write-then-Read Verification Sequence
//    Writes a fixed pattern to a set of addresses, then reads back to confirm.
//    Comparison is done inside the scoreboard through the monitor.
// =============================================================================
class axi4_wr_rd_check_seq extends axi4_base_seq;

    `uvm_object_utils(axi4_wr_rd_check_seq)

    int unsigned num_locations = 16;

    function new(string name = "axi4_wr_rd_check_seq");
        super.new(name);
    endfunction

    task body();
        axi4_seq_item wr_txn, rd_txn;
        logic [31:0] base_addr;

        `uvm_info("AXI4_WR_RD_CHK", "Starting write-then-read-back check sequence", UVM_MEDIUM)

        for (int i = 0; i < num_locations; i++) begin
            base_addr = i * 4;  // word-aligned addresses 0, 4, 8, ...

            // --- Write Phase ---
            wr_txn = axi4_seq_item::type_id::create("wr_txn");
            start_item(wr_txn);
            if (!wr_txn.randomize() with {
                txn_type == axi4_seq_item::AXI4_WRITE;
                addr     == base_addr;
                wstrb    == 4'b1111;
            }) `uvm_fatal("AXI4_WR_RD_CHK", "Write randomization failed")
            finish_item(wr_txn);
            `uvm_info("AXI4_WR_RD_CHK", $sformatf("WRITE  addr=0x%08h data=0x%08h", wr_txn.addr, wr_txn.data), UVM_MEDIUM)

            // --- Read Phase ---
            rd_txn = axi4_seq_item::type_id::create("rd_txn");
            start_item(rd_txn);
            if (!rd_txn.randomize() with {
                txn_type == axi4_seq_item::AXI4_READ;
                addr     == base_addr;
            }) `uvm_fatal("AXI4_WR_RD_CHK", "Read randomization failed")
            finish_item(rd_txn);
            `uvm_info("AXI4_WR_RD_CHK", $sformatf("READ   addr=0x%08h", rd_txn.addr), UVM_MEDIUM)
        end

        `uvm_info("AXI4_WR_RD_CHK", "Write-then-read-back check sequence complete", UVM_MEDIUM)
    endtask

endclass

`endif // AXI4_SEQUENCES
