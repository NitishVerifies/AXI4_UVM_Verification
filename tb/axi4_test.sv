// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_test.sv
// Author    : Nitish
// Description:
//   UVM test hierarchy for AXI4-Lite verification.
//
//   Tests defined:
//     1. axi4_base_test      – Common build_phase; not run directly
//     2. axi4_write_test     – 30 random write transactions
//     3. axi4_read_test      – Pre-writes then 30 reads to verify data
//     4. axi4_rw_test        – 50 interleaved read-write transactions
//     5. axi4_stress_test    – 200 random R/W transactions (max stimulus)
//     6. axi4_error_test     – 15 out-of-range address transactions (SLVERR)
//     7. axi4_wr_rd_chk_test – Write-then-read-back verification
//
//   All tests use +UVM_TESTNAME on the command line to select the test, e.g.:
//       vsim tb_top +UVM_TESTNAME=axi4_stress_test
// =============================================================================

`ifndef AXI4_TEST
`define AXI4_TEST

// =============================================================================
// 1. Base Test – extended by all concrete tests
// =============================================================================
class axi4_base_test extends uvm_test;

    `uvm_component_utils(axi4_base_test)

    axi4_env env_h;

    function new(string name = "axi4_base_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env_h = axi4_env::type_id::create("env_h", this);
    endfunction

    function void end_of_elaboration_phase(uvm_phase phase);
        uvm_top.print_topology();
    endfunction

endclass


// =============================================================================
// 2. Write Test
// =============================================================================
class axi4_write_test extends axi4_base_test;

    `uvm_component_utils(axi4_write_test)

    function new(string name = "axi4_write_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        axi4_write_seq seq;
        phase.raise_objection(this, "axi4_write_test started");
        seq = axi4_write_seq::type_id::create("seq");
        seq.num_txns = 30;
        seq.start(env_h.agent_h.sequencer_h);
        #100ns;
        phase.drop_objection(this, "axi4_write_test done");
    endtask

endclass


// =============================================================================
// 3. Read Test – first writes data, then reads back
// =============================================================================
class axi4_read_test extends axi4_base_test;

    `uvm_component_utils(axi4_read_test)

    function new(string name = "axi4_read_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        axi4_write_seq wr_seq;
        axi4_read_seq  rd_seq;
        phase.raise_objection(this, "axi4_read_test started");

        // Prime the memory with writes first
        wr_seq = axi4_write_seq::type_id::create("wr_seq");
        wr_seq.num_txns = 30;
        wr_seq.start(env_h.agent_h.sequencer_h);
        #50ns;

        // Now read back
        rd_seq = axi4_read_seq::type_id::create("rd_seq");
        rd_seq.num_txns = 30;
        rd_seq.start(env_h.agent_h.sequencer_h);
        #100ns;

        phase.drop_objection(this, "axi4_read_test done");
    endtask

endclass


// =============================================================================
// 4. Read-Write Interleaved Test
// =============================================================================
class axi4_rw_test extends axi4_base_test;

    `uvm_component_utils(axi4_rw_test)

    function new(string name = "axi4_rw_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        axi4_rw_seq seq;
        phase.raise_objection(this, "axi4_rw_test started");
        seq = axi4_rw_seq::type_id::create("seq");
        seq.num_txns = 50;
        seq.start(env_h.agent_h.sequencer_h);
        #100ns;
        phase.drop_objection(this, "axi4_rw_test done");
    endtask

endclass


// =============================================================================
// 5. Stress Test – maximum stimulus
// =============================================================================
class axi4_stress_test extends axi4_base_test;

    `uvm_component_utils(axi4_stress_test)

    function new(string name = "axi4_stress_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        axi4_stress_seq seq;
        phase.raise_objection(this, "axi4_stress_test started");
        seq = axi4_stress_seq::type_id::create("seq");
        seq.num_txns = 200;
        seq.start(env_h.agent_h.sequencer_h);
        #200ns;
        phase.drop_objection(this, "axi4_stress_test done");
    endtask

endclass


// =============================================================================
// 6. Error Address Test – triggers SLVERR on out-of-range addresses
// =============================================================================
class axi4_error_test extends axi4_base_test;

    `uvm_component_utils(axi4_error_test)

    function new(string name = "axi4_error_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        axi4_error_seq seq;
        phase.raise_objection(this, "axi4_error_test started");
        seq = axi4_error_seq::type_id::create("seq");
        seq.num_txns = 15;
        seq.start(env_h.agent_h.sequencer_h);
        #100ns;
        phase.drop_objection(this, "axi4_error_test done");
    endtask

endclass


// =============================================================================
// 7. Write-Read-Check Test
// =============================================================================
class axi4_wr_rd_chk_test extends axi4_base_test;

    `uvm_component_utils(axi4_wr_rd_chk_test)

    function new(string name = "axi4_wr_rd_chk_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        axi4_wr_rd_check_seq seq;
        phase.raise_objection(this, "axi4_wr_rd_chk_test started");
        seq = axi4_wr_rd_check_seq::type_id::create("seq");
        seq.num_locations = 16;
        seq.start(env_h.agent_h.sequencer_h);
        #200ns;
        phase.drop_objection(this, "axi4_wr_rd_chk_test done");
    endtask

endclass

`endif // AXI4_TEST
