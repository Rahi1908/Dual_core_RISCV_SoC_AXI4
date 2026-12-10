module axil_uart #(
    parameter CLK_HZ = 50_000_000,
    parameter BAUD   = 115200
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
    input  wire        s_axil_rready,

    output wire        uart_tx
);

    localparam CLKS_PER_BIT = CLK_HZ / BAUD;

    
    wire wr_en = s_axil_awvalid & s_axil_wvalid & ~s_axil_bvalid;
    assign s_axil_awready = wr_en;
    assign s_axil_wready  = wr_en;
    assign s_axil_bresp   = 2'b00;

    always @(posedge clk) begin
        if (!resetn)            s_axil_bvalid <= 1'b0;
        else if (wr_en)         s_axil_bvalid <= 1'b1;
        else if (s_axil_bready) s_axil_bvalid <= 1'b0;
    end

   
    reg        busy;
    reg        tx_r;
    reg [9:0]  shreg;
    reg [3:0]  bit_cnt;
    reg [15:0] baud_cnt;

    wire tx_start = wr_en & (s_axil_awaddr[3:2] == 2'd0) & ~busy;

    assign uart_tx = tx_r;

    always @(posedge clk) begin
        if (!resetn) begin
            busy     <= 1'b0;
            tx_r     <= 1'b1;
            shreg    <= 10'h3FF;
            bit_cnt  <= 4'd0;
            baud_cnt <= 16'd0;
        end else if (!busy) begin
            if (tx_start) begin
                shreg    <= {1'b1, s_axil_wdata[7:0], 1'b0};   
                busy     <= 1'b1;
                bit_cnt  <= 4'd0;
                baud_cnt <= CLKS_PER_BIT - 1;
                tx_r     <= 1'b0;                              
            end
        end else begin
            if (baud_cnt == 0) begin
                baud_cnt <= CLKS_PER_BIT - 1;
                if (bit_cnt == 4'd9) begin
                    busy <= 1'b0;                              
                end else begin
                    bit_cnt <= bit_cnt + 1'b1;
                    tx_r    <= shreg[1];
                    shreg   <= {1'b1, shreg[9:1]};
                end
            end else begin
                baud_cnt <= baud_cnt - 1'b1;
            end
        end
    end

    
    assign s_axil_arready = s_axil_arvalid & ~s_axil_rvalid;
    assign s_axil_rresp   = 2'b00;

    always @(posedge clk) begin
        if (!resetn) begin
            s_axil_rvalid <= 1'b0;
            s_axil_rdata  <= 32'd0;
        end else if (s_axil_arready) begin
            s_axil_rdata  <= (s_axil_araddr[3:2] == 2'd1) ? {31'd0, busy} : 32'd0;
            s_axil_rvalid <= 1'b1;
        end else if (s_axil_rready) begin
            s_axil_rvalid <= 1'b0;
        end
    end

endmodule