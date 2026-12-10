module dual_core_top #(
    parameter CLK_HZ          = 50_000_000,
    parameter BAUD            = 115200,
    parameter RAM_ADDR_WIDTH  = 14,                 
    parameter INIT_FILE       = "",                 
    parameter [31:0] CORE0_BOOT  = 32'h0000_0000,
    parameter [31:0] CORE0_STACK = 32'h0000_1000,
    parameter [31:0] CORE1_BOOT  = 32'h0000_1000,
    parameter [31:0] CORE1_STACK = 32'h0000_2000
)(
    input  wire clk,
    input  wire resetn,
    output wire uart_tx,
    output wire trap0,
    output wire trap1
);

    
    wire        c0_awvalid, c0_awready, c0_wvalid, c0_wready, c0_bvalid, c0_bready;
    wire        c0_arvalid, c0_arready, c0_rvalid, c0_rready;
    wire [31:0] c0_awaddr, c0_wdata, c0_araddr, c0_rdata;
    wire [3:0]  c0_wstrb;
    wire [2:0]  c0_awprot, c0_arprot;

    
    wire        c1_awvalid, c1_awready, c1_wvalid, c1_wready, c1_bvalid, c1_bready;
    wire        c1_arvalid, c1_arready, c1_rvalid, c1_rready;
    wire [31:0] c1_awaddr, c1_wdata, c1_araddr, c1_rdata;
    wire [3:0]  c1_wstrb;
    wire [2:0]  c1_awprot, c1_arprot;

    wire core1_en;
    wire core1_resetn = resetn & core1_en;

    picorv32_axi #(
        .PROGADDR_RESET(CORE0_BOOT),
        .STACKADDR     (CORE0_STACK)
    ) core0 (
        .clk(clk), .resetn(resetn), .trap(trap0),
        .mem_axi_awvalid(c0_awvalid), .mem_axi_awready(c0_awready),
        .mem_axi_awaddr (c0_awaddr),  .mem_axi_awprot (c0_awprot),
        .mem_axi_wvalid (c0_wvalid),  .mem_axi_wready (c0_wready),
        .mem_axi_wdata  (c0_wdata),   .mem_axi_wstrb  (c0_wstrb),
        .mem_axi_bvalid (c0_bvalid),  .mem_axi_bready (c0_bready),
        .mem_axi_arvalid(c0_arvalid), .mem_axi_arready(c0_arready),
        .mem_axi_araddr (c0_araddr),  .mem_axi_arprot (c0_arprot),
        .mem_axi_rvalid (c0_rvalid),  .mem_axi_rready (c0_rready),
        .mem_axi_rdata  (c0_rdata),
        .pcpi_valid(), .pcpi_insn(), .pcpi_rs1(), .pcpi_rs2(),
        .pcpi_wr(1'b0), .pcpi_rd(32'd0), .pcpi_wait(1'b0), .pcpi_ready(1'b0),
        .irq(32'd0), .eoi(),
        .trace_valid(), .trace_data()
    );

    picorv32_axi #(
        .PROGADDR_RESET(CORE1_BOOT),
        .STACKADDR     (CORE1_STACK)
    ) core1 (
        .clk(clk), .resetn(core1_resetn), .trap(trap1),
        .mem_axi_awvalid(c1_awvalid), .mem_axi_awready(c1_awready),
        .mem_axi_awaddr (c1_awaddr),  .mem_axi_awprot (c1_awprot),
        .mem_axi_wvalid (c1_wvalid),  .mem_axi_wready (c1_wready),
        .mem_axi_wdata  (c1_wdata),   .mem_axi_wstrb  (c1_wstrb),
        .mem_axi_bvalid (c1_bvalid),  .mem_axi_bready (c1_bready),
        .mem_axi_arvalid(c1_arvalid), .mem_axi_arready(c1_arready),
        .mem_axi_araddr (c1_araddr),  .mem_axi_arprot (c1_arprot),
        .mem_axi_rvalid (c1_rvalid),  .mem_axi_rready (c1_rready),
        .mem_axi_rdata  (c1_rdata),
        .pcpi_valid(), .pcpi_insn(), .pcpi_rs1(), .pcpi_rs2(),
        .pcpi_wr(1'b0), .pcpi_rd(32'd0), .pcpi_wait(1'b0), .pcpi_ready(1'b0),
        .irq(32'd0), .eoi(),
        .trace_valid(), .trace_data()
    );


    wire [31:0] ram_awaddr, ram_wdata, ram_araddr, ram_rdata;
    wire [3:0]  ram_wstrb;
    wire [1:0]  ram_bresp, ram_rresp;
    wire        ram_awvalid, ram_awready, ram_wvalid, ram_wready, ram_bvalid, ram_bready;
    wire        ram_arvalid, ram_arready, ram_rvalid, ram_rready;
   
    wire [31:0] uart_awaddr, uart_wdata, uart_araddr, uart_rdata;
    wire [3:0]  uart_wstrb;
    wire [1:0]  uart_bresp, uart_rresp;
    wire        uart_awvalid, uart_awready, uart_wvalid, uart_wready, uart_bvalid, uart_bready;
    wire        uart_arvalid, uart_arready, uart_rvalid, uart_rready;
   
    wire [31:0] mtx_awaddr, mtx_wdata, mtx_araddr, mtx_rdata;
    wire [3:0]  mtx_wstrb;
    wire [1:0]  mtx_bresp, mtx_rresp;
    wire        mtx_awvalid, mtx_awready, mtx_wvalid, mtx_wready, mtx_bvalid, mtx_bready;
    wire        mtx_arvalid, mtx_arready, mtx_rvalid, mtx_rready;

    
    axil_crossbar #(.NM(2), .NS(3)) xbar (
        .clk(clk), .resetn(resetn),

        .mst_awaddr ({c1_awaddr,  c0_awaddr }),
        .mst_awvalid({c1_awvalid, c0_awvalid}),
        .mst_awready({c1_awready, c0_awready}),
        .mst_wdata  ({c1_wdata,   c0_wdata  }),
        .mst_wstrb  ({c1_wstrb,   c0_wstrb  }),
        .mst_wvalid ({c1_wvalid,  c0_wvalid }),
        .mst_wready ({c1_wready,  c0_wready }),
        .mst_bresp  (),
        .mst_bvalid ({c1_bvalid,  c0_bvalid }),
        .mst_bready ({c1_bready,  c0_bready }),
        .mst_araddr ({c1_araddr,  c0_araddr }),
        .mst_arvalid({c1_arvalid, c0_arvalid}),
        .mst_arready({c1_arready, c0_arready}),
        .mst_rdata  ({c1_rdata,   c0_rdata  }),
        .mst_rresp  (),
        .mst_rvalid ({c1_rvalid,  c0_rvalid }),
        .mst_rready ({c1_rready,  c0_rready }),

        .slv_awaddr ({mtx_awaddr,  uart_awaddr,  ram_awaddr }),
        .slv_awvalid({mtx_awvalid, uart_awvalid, ram_awvalid}),
        .slv_awready({mtx_awready, uart_awready, ram_awready}),
        .slv_wdata  ({mtx_wdata,   uart_wdata,   ram_wdata  }),
        .slv_wstrb  ({mtx_wstrb,   uart_wstrb,   ram_wstrb  }),
        .slv_wvalid ({mtx_wvalid,  uart_wvalid,  ram_wvalid }),
        .slv_wready ({mtx_wready,  uart_wready,  ram_wready }),
        .slv_bresp  ({mtx_bresp,   uart_bresp,   ram_bresp  }),
        .slv_bvalid ({mtx_bvalid,  uart_bvalid,  ram_bvalid }),
        .slv_bready ({mtx_bready,  uart_bready,  ram_bready }),
        .slv_araddr ({mtx_araddr,  uart_araddr,  ram_araddr }),
        .slv_arvalid({mtx_arvalid, uart_arvalid, ram_arvalid}),
        .slv_arready({mtx_arready, uart_arready, ram_arready}),
        .slv_rdata  ({mtx_rdata,   uart_rdata,   ram_rdata  }),
        .slv_rresp  ({mtx_rresp,   uart_rresp,   ram_rresp  }),
        .slv_rvalid ({mtx_rvalid,  uart_rvalid,  ram_rvalid }),
        .slv_rready ({mtx_rready,  uart_rready,  ram_rready })
    );

   
    axil_ram #(.ADDR_WIDTH(RAM_ADDR_WIDTH), .INIT_FILE(INIT_FILE)) ram (
        .clk(clk), .resetn(resetn),
        .s_axil_awaddr(ram_awaddr), .s_axil_awvalid(ram_awvalid), .s_axil_awready(ram_awready),
        .s_axil_wdata(ram_wdata), .s_axil_wstrb(ram_wstrb),
        .s_axil_wvalid(ram_wvalid), .s_axil_wready(ram_wready),
        .s_axil_bresp(ram_bresp), .s_axil_bvalid(ram_bvalid), .s_axil_bready(ram_bready),
        .s_axil_araddr(ram_araddr), .s_axil_arvalid(ram_arvalid), .s_axil_arready(ram_arready),
        .s_axil_rdata(ram_rdata), .s_axil_rresp(ram_rresp),
        .s_axil_rvalid(ram_rvalid), .s_axil_rready(ram_rready)
    );

    axil_uart #(.CLK_HZ(CLK_HZ), .BAUD(BAUD)) uart (
        .clk(clk), .resetn(resetn),
        .s_axil_awaddr(uart_awaddr), .s_axil_awvalid(uart_awvalid), .s_axil_awready(uart_awready),
        .s_axil_wdata(uart_wdata), .s_axil_wstrb(uart_wstrb),
        .s_axil_wvalid(uart_wvalid), .s_axil_wready(uart_wready),
        .s_axil_bresp(uart_bresp), .s_axil_bvalid(uart_bvalid), .s_axil_bready(uart_bready),
        .s_axil_araddr(uart_araddr), .s_axil_arvalid(uart_arvalid), .s_axil_arready(uart_arready),
        .s_axil_rdata(uart_rdata), .s_axil_rresp(uart_rresp),
        .s_axil_rvalid(uart_rvalid), .s_axil_rready(uart_rready),
        .uart_tx(uart_tx)
    );

    axil_mutex mtx (
        .clk(clk), .resetn(resetn),
        .s_axil_awaddr(mtx_awaddr), .s_axil_awvalid(mtx_awvalid), .s_axil_awready(mtx_awready),
        .s_axil_wdata(mtx_wdata), .s_axil_wstrb(mtx_wstrb),
        .s_axil_wvalid(mtx_wvalid), .s_axil_wready(mtx_wready),
        .s_axil_bresp(mtx_bresp), .s_axil_bvalid(mtx_bvalid), .s_axil_bready(mtx_bready),
        .s_axil_araddr(mtx_araddr), .s_axil_arvalid(mtx_arvalid), .s_axil_arready(mtx_arready),
        .s_axil_rdata(mtx_rdata), .s_axil_rresp(mtx_rresp),
        .s_axil_rvalid(mtx_rvalid), .s_axil_rready(mtx_rready),
        .core1_en(core1_en)
    );

endmodule