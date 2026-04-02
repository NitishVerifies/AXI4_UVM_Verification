// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_driver.sv
// Author    : Nitish
// Description:
//   UVM driver that converts axi4_seq_item transactions into cycle-accurate
//   AXI4-Lite bus activity using the interface clocking block.
//
//   Write path:
//     1. Assert AW channel (awaddr, awprot, awvalid) and W channel (wdata,
//        wstrb, wvalid) simultaneously.
//     2. Wait for awready and wready handshakes (may arrive same or different
//        cycles).
//     3. Assert bready and wait for bvalid; capture bresp.
//
//   Read path:
//     1. Assert AR channel (araddr, arprot, arvalid).
//     2. Wait for arready.
//     3. Assert rready and wait for rvalid; capture rdata, rresp.
// =============================================================================

`ifndef AXI4_DRIVER
`define AXI4_DRIVER

class axi4_driver extends uvm_driver #(axi4_seq_item);

    `uvm_component_utils(axi4_driver)

    // Virtual interface handle – set by the agent via config DB
    virtual axi4_if #(.DATA_WIDTH(32), .ADDR_WIDTH(32)) vif;

    function new(string name = "axi4_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    // -------------------------------------------------------------------------
    // build_phase – retrieve virtual interface
    // -------------------------------------------------------------------------
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual axi4_if #(.DATA_WIDTH(32), .ADDR_WIDTH(32)))::get(
                this, "", "AXI4_VIF", vif))
            `uvm_fatal("AXI4_DRIVER", "Failed to get virtual interface from config DB")
    endfunction

    // -------------------------------------------------------------------------
    // run_phase – main driver loop
    // -------------------------------------------------------------------------
    task run_phase(uvm_phase phase);
        axi4_seq_item txn;

        // De-assert all outputs at reset
        drive_idle();
        // Wait for reset de-assertion
        @(posedge vif.aclk);
        wait (vif.aresetn === 1'b1);
        @(posedge vif.aclk);

        forever begin
            seq_item_port.get_next_item(txn);
            `uvm_info("AXI4_DRIVER", $sformatf("Driving: %s", txn.convert2string()), UVM_HIGH)

            case (txn.txn_type)
                axi4_seq_item::AXI4_WRITE : drive_write(txn);
                axi4_seq_item::AXI4_READ  : drive_read(txn);
                default: `uvm_error("AXI4_DRIVER", "Unknown txn_type")
            endcase

            seq_item_port.item_done();
        end
    endtask

    // -------------------------------------------------------------------------
    // drive_idle – de-assert all master outputs
    // -------------------------------------------------------------------------
    task drive_idle();
        vif.driver_cb.awaddr  <= '0;
        vif.driver_cb.awprot  <= '0;
        vif.driver_cb.awvalid <= 1'b0;
        vif.driver_cb.wdata   <= '0;
        vif.driver_cb.wstrb   <= '0;
        vif.driver_cb.wvalid  <= 1'b0;
        vif.driver_cb.bready  <= 1'b0;
        vif.driver_cb.araddr  <= '0;
        vif.driver_cb.arprot  <= '0;
        vif.driver_cb.arvalid <= 1'b0;
        vif.driver_cb.rready  <= 1'b0;
    endtask

    // -------------------------------------------------------------------------
    // drive_write – AXI4-Lite write transaction
    // -------------------------------------------------------------------------
    task drive_write(axi4_seq_item txn);
        bit aw_done = 0;
        bit w_done  = 0;

        // Present AW and W channels simultaneously
        @(vif.driver_cb);
        vif.driver_cb.awaddr  <= txn.addr;
        vif.driver_cb.awprot  <= txn.prot;
        vif.driver_cb.awvalid <= 1'b1;
        vif.driver_cb.wdata   <= txn.data;
        vif.driver_cb.wstrb   <= txn.wstrb;
        vif.driver_cb.wvalid  <= 1'b1;

        // Wait for both handshakes (AW and W may complete in the same cycle)
        while (!aw_done || !w_done) begin
            @(vif.driver_cb);
            if (!aw_done && vif.driver_cb.awready) begin
                vif.driver_cb.awvalid <= 1'b0;
                aw_done = 1;
            end
            if (!w_done && vif.driver_cb.wready) begin
                vif.driver_cb.wvalid <= 1'b0;
                w_done = 1;
            end
        end

        // Assert BREADY and wait for BVALID
        vif.driver_cb.bready <= 1'b1;
        @(vif.driver_cb);
        while (!vif.driver_cb.bvalid)
            @(vif.driver_cb);

        txn.bresp = vif.driver_cb.bresp;
        txn.resp_ok = (txn.bresp == 2'b00);
        vif.driver_cb.bready <= 1'b0;

        `uvm_info("AXI4_DRIVER",
            $sformatf("WRITE DONE addr=0x%08h data=0x%08h bresp=%02b",
                      txn.addr, txn.data, txn.bresp), UVM_MEDIUM)
    endtask

    // -------------------------------------------------------------------------
    // drive_read – AXI4-Lite read transaction
    // -------------------------------------------------------------------------
    task drive_read(axi4_seq_item txn);
        // Assert AR channel
        @(vif.driver_cb);
        vif.driver_cb.araddr  <= txn.addr;
        vif.driver_cb.arprot  <= txn.prot;
        vif.driver_cb.arvalid <= 1'b1;

        // Wait for ARREADY
        @(vif.driver_cb);
        while (!vif.driver_cb.arready)
            @(vif.driver_cb);

        vif.driver_cb.arvalid <= 1'b0;

        // Assert RREADY and wait for RVALID
        vif.driver_cb.rready  <= 1'b1;
        @(vif.driver_cb);
        while (!vif.driver_cb.rvalid)
            @(vif.driver_cb);

        txn.rdata   = vif.driver_cb.rdata;
        txn.rresp   = vif.driver_cb.rresp;
        txn.resp_ok = (txn.rresp == 2'b00);
        vif.driver_cb.rready  <= 1'b0;

        `uvm_info("AXI4_DRIVER",
            $sformatf("READ  DONE addr=0x%08h rdata=0x%08h rresp=%02b",
                      txn.addr, txn.rdata, txn.rresp), UVM_MEDIUM)
    endtask

endclass

`endif // AXI4_DRIVER
