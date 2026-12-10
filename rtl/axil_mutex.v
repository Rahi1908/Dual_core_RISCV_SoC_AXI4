module axil_mutex (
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

    output wire        core1_en
);

    reg        locked;
    reg [31:0] mailbox;
    reg        core1_en_r;
    assign core1_en = core1_en_r;

    
    wire wr_en = s_axil_awvalid & s_axil_wvalid & ~s_axil_bvalid;
    assign s_axil_awready = wr_en;
    assign s_axil_wready  = wr_en;
    assign s_axil_bresp   = 2'b00;

    always @(posedge clk) begin
        if (!resetn)            s_axil_bvalid <= 1'b0;
        else if (wr_en)         s_axil_bvalid <= 1'b1;
        else if (s_axil_bready) s_axil_bvalid <= 1'b0;
    end

    
    assign s_axil_arready = s_axil_arvalid & ~s_axil_rvalid;
    assign s_axil_rresp   = 2'b00;

    wire rd_lock = s_axil_arready & (s_axil_araddr[3:2] == 2'd0);

    always @(posedge clk) begin
        if (!resetn) begin
            s_axil_rvalid <= 1'b0;
            s_axil_rdata  <= 32'd0;
        end else if (s_axil_arready) begin
            case (s_axil_araddr[3:2])
                2'd0:    s_axil_rdata <= {31'd0, locked};       
                2'd1:    s_axil_rdata <= mailbox;
                2'd2:    s_axil_rdata <= {31'd0, core1_en_r};
                default: s_axil_rdata <= 32'd0;
            endcase
            s_axil_rvalid <= 1'b1;
        end else if (s_axil_rready) begin
            s_axil_rvalid <= 1'b0;
        end
    end

   
    always @(posedge clk) begin
        if (!resetn) begin
            locked     <= 1'b0;
            mailbox    <= 32'd0;
            core1_en_r <= 1'b0;
        end else begin
            
            if (wr_en) begin
                case (s_axil_awaddr[3:2])
                    2'd0: locked     <= 1'b0;
                    2'd1: mailbox    <= s_axil_wdata;
                    2'd2: core1_en_r <= s_axil_wdata[0];
                    default: ;
                endcase
            end
            
            if (rd_lock & ~locked)
                locked <= 1'b1;
        end
    end

endmodule