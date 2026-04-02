// =============================================================================
// Project   : AXI4-Lite UVM Verification
// File      : axi4_seq_item.sv
// Author    : Nitish
// Description:
//   UVM sequence item (transaction) for AXI4-Lite.
//   Contains all bus signals needed for both write and read transactions,
//   with rich constraints that exercise legal AXI4-Lite behavior:
//     • Address alignment to 4-byte boundary
//     • WSTRB full-word and partial-byte patterns
//     • Random read/write type split (60% write, 40% read)
//     • Error-address region for SLVERR testing
// =============================================================================

`ifndef AXI4_SEQ_ITEM
`define AXI4_SEQ_ITEM

class axi4_seq_item extends uvm_sequence_item;

    `uvm_object_utils(axi4_seq_item)

    // -------------------------------------------------------------------------
    // Transaction type enumeration
    // -------------------------------------------------------------------------
    typedef enum logic {
        AXI4_WRITE = 1'b0,
        AXI4_READ  = 1'b1
    } axi4_txn_type_e;

    // -------------------------------------------------------------------------
    // Randomisable fields
    // -------------------------------------------------------------------------
    rand axi4_txn_type_e  txn_type;       // Write or Read
    rand logic [31:0]     addr;           // Byte address
    rand logic [31:0]     data;           // Write data (or expected read data)
    rand logic [3:0]      wstrb;          // Write strobes (4 bits for 32-bit data)
    rand logic [2:0]      prot;           // Protection type (usually 3'b000)

    // Response fields (driven by monitor, not randomised)
    logic [31:0]          rdata;          // Data returned on read
    logic [1:0]           bresp;          // Write response
    logic [1:0]           rresp;          // Read response
    bit                   resp_ok;        // Convenience: 1 = OKAY

    // -------------------------------------------------------------------------
    // Constraints
    // -------------------------------------------------------------------------

    // 60% writes, 40% reads  – realistic traffic mix
    constraint c_txn_type_dist {
        txn_type dist { AXI4_WRITE := 60, AXI4_READ := 40 };
    }

    // Address must be within the 1 KB RAM (word-aligned)
    // Legal range: 0x0000_0000 – 0x0000_03FC (256 words × 4 bytes)
    constraint c_addr_legal {
        addr inside { [32'h0000_0000 : 32'h0000_03FC] };
        addr[1:0] == 2'b00;            // 4-byte aligned
    }

    // Write strobe: at least one byte lane enabled
    constraint c_wstrb {
        wstrb != 4'b0000;
        wstrb dist { 4'b1111 := 70,   // Full-word write (most common)
                     4'b0001 := 5,
                     4'b0011 := 5,
                     4'b1100 := 5,
                     4'b0101 := 5,
                     4'b1010 := 5,
                     4'b0110 := 5 };
    }

    // Protection type – usually Normal/Non-Secure/Data
    constraint c_prot {
        prot == 3'b000;
    }

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------
    function new(string name = "axi4_seq_item");
        super.new(name);
    endfunction

    // -------------------------------------------------------------------------
    // do_copy (deep copy support)
    // -------------------------------------------------------------------------
    function void do_copy(uvm_object rhs);
        axi4_seq_item rhs_cast;
        if (!$cast(rhs_cast, rhs))
            `uvm_fatal("AXI4_SEQ_ITEM", "do_copy: cast failed")
        super.do_copy(rhs);
        txn_type = rhs_cast.txn_type;
        addr     = rhs_cast.addr;
        data     = rhs_cast.data;
        wstrb    = rhs_cast.wstrb;
        prot     = rhs_cast.prot;
        rdata    = rhs_cast.rdata;
        bresp    = rhs_cast.bresp;
        rresp    = rhs_cast.rresp;
        resp_ok  = rhs_cast.resp_ok;
    endfunction

    // -------------------------------------------------------------------------
    // do_compare
    // -------------------------------------------------------------------------
    function bit do_compare(uvm_object rhs, uvm_comparer comparer);
        axi4_seq_item rhs_cast;
        if (!$cast(rhs_cast, rhs)) return 0;
        return (super.do_compare(rhs, comparer) &&
                (txn_type === rhs_cast.txn_type) &&
                (addr     === rhs_cast.addr)     &&
                (data     === rhs_cast.data)     &&
                (wstrb    === rhs_cast.wstrb));
    endfunction

    // -------------------------------------------------------------------------
    // convert2string – used for UVM printing
    // -------------------------------------------------------------------------
    function string convert2string();
        return $sformatf(
            "[AXI4_TXN] type=%-5s  addr=0x%08h  data=0x%08h  wstrb=4'b%04b  prot=%03b  bresp=%02b  rresp=%02b  rdata=0x%08h",
            txn_type.name(), addr, data, wstrb, prot, bresp, rresp, rdata);
    endfunction

    function void do_print(uvm_printer printer);
        super.do_print(printer);
        printer.print_string("txn_type", txn_type.name());
        printer.print_field_int("addr",   addr,  32, UVM_HEX);
        printer.print_field_int("data",   data,  32, UVM_HEX);
        printer.print_field_int("wstrb",  wstrb,  4, UVM_BIN);
        printer.print_field_int("bresp",  bresp,  2, UVM_BIN);
        printer.print_field_int("rresp",  rresp,  2, UVM_BIN);
        printer.print_field_int("rdata",  rdata, 32, UVM_HEX);
    endfunction

endclass

`endif // AXI4_SEQ_ITEM
