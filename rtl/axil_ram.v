module axil_ram #(
    parameter ADDR_WIDTH = 14,          
    parameter INIT_FILE  = ""           
)(
    input  wire        clk,
    input  wire        resetn,

    input  wire [31:0] s_axil_awaddr,
    input  wire        s_axil_awvalid,
    output wire        s_axil_awready,
    input  wire [31:0] s_axil_wdata,
    input  wire [3:0]  s_axil_wstrb,
    input  wire        s_axil_wvalid,
    output wire        s_axil_wready,
    output wire [1:0]  s_axil_bresp,
    output reg         s_axil_bvalid,
    input  wire        s_axil_bready,
    input  wire [31:0] s_axil_araddr,
    input  wire        s_axil_arvalid,
    output wire        s_axil_arready,
    output reg  [31:0] s_axil_rdata,
    output wire [1:0]  s_axil_rresp,
    output reg         s_axil_rvalid,
    input  wire        s_axil_rready
);

    localparam DEPTH = 1 << (ADDR_WIDTH - 2);
    reg [31:0] mem [0:DEPTH-1];

    initial begin
        if (INIT_FILE != "") $readmemh(INIT_FILE, mem);
    end

    
    wire wr_en = s_axil_awvalid && s_axil_wvalid && !s_axil_bvalid;
    assign s_axil_awready = wr_en;
    assign s_axil_wready  = wr_en;
    assign s_axil_bresp   = 2'b00;

    wire [ADDR_WIDTH-3:0] wr_idx = s_axil_awaddr[ADDR_WIDTH-1:2];

    always @(posedge clk) begin
        if (wr_en) begin
            if (s_axil_wstrb[0]) mem[wr_idx][ 7: 0] <= s_axil_wdata[ 7: 0];
            if (s_axil_wstrb[1]) mem[wr_idx][15: 8] <= s_axil_wdata[15: 8];
            if (s_axil_wstrb[2]) mem[wr_idx][23:16] <= s_axil_wdata[23:16];
            if (s_axil_wstrb[3]) mem[wr_idx][31:24] <= s_axil_wdata[31:24];
        end
    end

    always @(posedge clk) begin
        if (!resetn)            s_axil_bvalid <= 1'b0;
        else if (wr_en)         s_axil_bvalid <= 1'b1;
        else if (s_axil_bready) s_axil_bvalid <= 1'b0;
    end

    
    assign s_axil_arready = s_axil_arvalid && !s_axil_rvalid;
    assign s_axil_rresp   = 2'b00;

    wire [ADDR_WIDTH-3:0] rd_idx = s_axil_araddr[ADDR_WIDTH-1:2];

    always @(posedge clk) begin
        if (!resetn) begin
            s_axil_rvalid <= 1'b0;
        end else if (s_axil_arready) begin
            s_axil_rdata  <= mem[rd_idx];
            s_axil_rvalid <= 1'b1;
        end else if (s_axil_rready) begin
            s_axil_rvalid <= 1'b0;
        end
    end

endmodule