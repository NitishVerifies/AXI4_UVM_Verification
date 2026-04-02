// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_monitor.sv
// Author    : Nitish
// Description:
//   Passive UVM monitor that observes the AXI4-Lite bus and reconstructs
//   completed transactions.  It publishes finished items on two analysis
//   ports so the scoreboard and coverage collector can subscribe independently.
//
//   Write monitoring:
//     Captures AW, W, and B channel handshakes and assembles a complete write
//     transaction.
//   Read monitoring:
//     Captures AR and R channel handshakes and assembles a complete read
//     transaction.
//   Both channels are monitored concurrently using forked tasks.
// =============================================================================

`ifndef AXI4_MONITOR
`define AXI4_MONITOR

class axi4_monitor extends uvm_monitor;

    `uvm_component_utils(axi4_monitor)

    // Virtual interface
    virtual axi4_if #(.DATA_WIDTH(32), .ADDR_WIDTH(32)) vif;

    // Analysis ports
    uvm_analysis_port #(axi4_seq_item) ap_write;  // Completed write txns
    uvm_analysis_port #(axi4_seq_item) ap_read;   // Completed read  txns

    function new(string name = "axi4_monitor", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // -------------------------------------------------------------------------
    // build_phase
    // -------------------------------------------------------------------------
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ap_write = new("ap_write", this);
        ap_read  = new("ap_read",  this);
        if (!uvm_config_db #(virtual axi4_if #(.DATA_WIDTH(32), .ADDR_WIDTH(32)))::get(
                this, "", "AXI4_VIF", vif))
            `uvm_fatal("AXI4_MONITOR", "Failed to get virtual interface")
    endfunction

    // -------------------------------------------------------------------------
    // run_phase – fork write and read monitor tasks
    // -------------------------------------------------------------------------
    task run_phase(uvm_phase phase);
        wait (vif.aresetn === 1'b1);
        @(posedge vif.aclk);
        fork
            monitor_write();
            monitor_read();
        join
    endtask

    // -------------------------------------------------------------------------
    // monitor_write – observe AW + W + B channels
    // -------------------------------------------------------------------------
    task monitor_write();
        axi4_seq_item txn;
        forever begin
            txn = axi4_seq_item::type_id::create("wr_mon_txn");
            txn.txn_type = axi4_seq_item::AXI4_WRITE;

            // Capture AW channel handshake
            @(vif.monitor_cb);
            while (!(vif.monitor_cb.awvalid && vif.monitor_cb.awready))
                @(vif.monitor_cb);
            txn.addr = vif.monitor_cb.awaddr;
            txn.prot = vif.monitor_cb.awprot;

            // Capture W channel handshake (may happen same or next cycle)
            while (!(vif.monitor_cb.wvalid && vif.monitor_cb.wready))
                @(vif.monitor_cb);
            txn.data  = vif.monitor_cb.wdata;
            txn.wstrb = vif.monitor_cb.wstrb;

            // Capture B channel handshake
            while (!(vif.monitor_cb.bvalid && vif.monitor_cb.bready))
                @(vif.monitor_cb);
            txn.bresp   = vif.monitor_cb.bresp;
            txn.resp_ok = (txn.bresp == 2'b00);

            `uvm_info("AXI4_MONITOR",
                $sformatf("WRITE OBSERVED %s", txn.convert2string()), UVM_HIGH)

            ap_write.write(txn);
        end
    endtask

    // -------------------------------------------------------------------------
    // monitor_read – observe AR + R channels
    // -------------------------------------------------------------------------
    task monitor_read();
        axi4_seq_item txn;
        forever begin
            txn = axi4_seq_item::type_id::create("rd_mon_txn");
            txn.txn_type = axi4_seq_item::AXI4_READ;

            // Capture AR channel handshake
            @(vif.monitor_cb);
            while (!(vif.monitor_cb.arvalid && vif.monitor_cb.arready))
                @(vif.monitor_cb);
            txn.addr = vif.monitor_cb.araddr;
            txn.prot = vif.monitor_cb.arprot;

            // Capture R channel handshake
            while (!(vif.monitor_cb.rvalid && vif.monitor_cb.rready))
                @(vif.monitor_cb);
            txn.rdata   = vif.monitor_cb.rdata;
            txn.rresp   = vif.monitor_cb.rresp;
            txn.resp_ok = (txn.rresp == 2'b00);

            `uvm_info("AXI4_MONITOR",
                $sformatf("READ  OBSERVED %s", txn.convert2string()), UVM_HIGH)

            ap_read.write(txn);
        end
    endtask

endclass

`endif // AXI4_MONITOR
