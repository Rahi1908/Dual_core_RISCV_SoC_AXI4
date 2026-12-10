module axil_crossbar #(
    parameter NM = 2,
    parameter NS = 3
)(
    input  wire             clk,
    input  wire             resetn,

    input  wire [NM*32-1:0] mst_awaddr,
    input  wire [NM-1:0]    mst_awvalid,
    output wire [NM-1:0]    mst_awready,
    input  wire [NM*32-1:0] mst_wdata,
    input  wire [NM*4-1:0]  mst_wstrb,
    input  wire [NM-1:0]    mst_wvalid,
    output wire [NM-1:0]    mst_wready,
    output wire [NM*2-1:0]  mst_bresp,
    output wire [NM-1:0]    mst_bvalid,
    input  wire [NM-1:0]    mst_bready,
    input  wire [NM*32-1:0] mst_araddr,
    input  wire [NM-1:0]    mst_arvalid,
    output wire [NM-1:0]    mst_arready,
    output wire [NM*32-1:0] mst_rdata,
    output wire [NM*2-1:0]  mst_rresp,
    output wire [NM-1:0]    mst_rvalid,
    input  wire [NM-1:0]    mst_rready,

    output wire [NS*32-1:0] slv_awaddr,
    output wire [NS-1:0]    slv_awvalid,
    input  wire [NS-1:0]    slv_awready,
    output wire [NS*32-1:0] slv_wdata,
    output wire [NS*4-1:0]  slv_wstrb,
    output wire [NS-1:0]    slv_wvalid,
    input  wire [NS-1:0]    slv_wready,
    input  wire [NS*2-1:0]  slv_bresp,
    input  wire [NS-1:0]    slv_bvalid,
    output wire [NS-1:0]    slv_bready,
    output wire [NS*32-1:0] slv_araddr,
    output wire [NS-1:0]    slv_arvalid,
    input  wire [NS-1:0]    slv_arready,
    input  wire [NS*32-1:0] slv_rdata,
    input  wire [NS*2-1:0]  slv_rresp,
    input  wire [NS-1:0]    slv_rvalid,
    output wire [NS-1:0]    slv_rready
);

    localparam MW = (NM > 1) ? $clog2(NM) : 1;   
    localparam SW = $clog2(NS + 1);              
    genvar gm, gs;

    function [SW-1:0] decode;
        input [31:0] a;
        begin
            if (a[31:28] < NS) decode = a[31:28];
            else               decode = NS;
        end
    endfunction

    wire [NM*SW-1:0] aw_dec, ar_dec;
    generate
        for (gm = 0; gm < NM; gm = gm + 1) begin : g_dec
            assign aw_dec[gm*SW +: SW] = decode(mst_awaddr[gm*32 +: 32]);
            assign ar_dec[gm*SW +: SW] = decode(mst_araddr[gm*32 +: 32]);
        end
    endgenerate

    reg  [NM-1:0]    w_act;
    reg  [NM*SW-1:0] w_sel;
    reg  [NM-1:0]    aw_done;
    reg  [NM-1:0]    w_done;
    reg  [NM-1:0]    e_bvalid;
    reg  [NS-1:0]    sw_busy;
    reg  [NS*MW-1:0] sw_own;
    reg  [NS*MW-1:0] sw_last;

    wire [NS*NM-1:0] w_req;
    wire [NM-1:0]    w_err_req;
    reg  [NS*NM-1:0] w_gnt;

    generate
        for (gm = 0; gm < NM; gm = gm + 1) begin : g_wreq
            assign w_err_req[gm] = mst_awvalid[gm] & ~w_act[gm] &
                                   (aw_dec[gm*SW +: SW] == NS);
            for (gs = 0; gs < NS; gs = gs + 1) begin : g_s
                assign w_req[gs*NM + gm] = mst_awvalid[gm] & ~w_act[gm] & ~sw_busy[gs] &
                                           (aw_dec[gm*SW +: SW] == gs);
            end
        end
    endgenerate

    integer ai, ak, am;
    reg     af;
    always @* begin
        w_gnt = {NS*NM{1'b0}};
        for (ai = 0; ai < NS; ai = ai + 1) begin
            af = 1'b0;
            for (ak = 1; ak <= NM; ak = ak + 1) begin
                am = (sw_last[ai*MW +: MW] + ak) % NM;
                if (!af && w_req[ai*NM + am]) begin
                    w_gnt[ai*NM + am] = 1'b1;
                    af = 1'b1;
                end
            end
        end
    end

    integer wi, wn;
    always @(posedge clk) begin
        if (!resetn) begin
            w_act    <= {NM{1'b0}};
            w_sel    <= {NM*SW{1'b0}};
            aw_done  <= {NM{1'b0}};
            w_done   <= {NM{1'b0}};
            e_bvalid <= {NM{1'b0}};
            sw_busy  <= {NS{1'b0}};
            sw_own   <= {NS*MW{1'b0}};
            for (wi = 0; wi < NS; wi = wi + 1)
                sw_last[wi*MW +: MW] <= NM - 1;
        end else begin
            for (wn = 0; wn < NM; wn = wn + 1) begin
                if (mst_awvalid[wn] & mst_awready[wn]) aw_done[wn] <= 1'b1;
                if (mst_wvalid[wn]  & mst_wready[wn])  w_done[wn]  <= 1'b1;

                if (w_act[wn] & (w_sel[wn*SW +: SW] == NS) & ~e_bvalid[wn] &
                    (aw_done[wn] | (mst_awvalid[wn] & mst_awready[wn])) &
                    (w_done[wn]  | (mst_wvalid[wn]  & mst_wready[wn])))
                    e_bvalid[wn] <= 1'b1;

                if (mst_bvalid[wn] & mst_bready[wn]) begin
                    w_act[wn]    <= 1'b0;
                    aw_done[wn]  <= 1'b0;
                    w_done[wn]   <= 1'b0;
                    e_bvalid[wn] <= 1'b0;
                    if (w_sel[wn*SW +: SW] != NS)
                        sw_busy[w_sel[wn*SW +: SW]] <= 1'b0;
                end

                if (w_err_req[wn]) begin
                    w_act[wn]          <= 1'b1;
                    w_sel[wn*SW +: SW] <= NS;
                end
            end

            for (wi = 0; wi < NS; wi = wi + 1)
                for (wn = 0; wn < NM; wn = wn + 1)
                    if (w_gnt[wi*NM + wn]) begin
                        sw_busy[wi]          <= 1'b1;
                        sw_own[wi*MW +: MW]  <= wn;
                        sw_last[wi*MW +: MW] <= wn;
                        w_act[wn]            <= 1'b1;
                        w_sel[wn*SW +: SW]   <= wi;
                    end
        end
    end

    generate
        for (gm = 0; gm < NM; gm = gm + 1) begin : g_wm
            wire [SW-1:0] ws = w_sel[gm*SW +: SW];
            wire          we = (ws == NS);
            assign mst_awready[gm] = w_act[gm] & ~aw_done[gm] & (we ? 1'b1 : slv_awready[ws]);
            assign mst_wready[gm]  = w_act[gm] & ~w_done[gm]  & (we ? 1'b1 : slv_wready[ws]);
            assign mst_bvalid[gm]  = w_act[gm] & (we ? e_bvalid[gm] : slv_bvalid[ws]);
            assign mst_bresp[gm*2 +: 2] = we ? 2'b11 : slv_bresp[ws*2 +: 2];
        end
    endgenerate

    generate
        for (gs = 0; gs < NS; gs = gs + 1) begin : g_ws
            wire [MW-1:0] o = sw_own[gs*MW +: MW];
            assign slv_awaddr[gs*32 +: 32] = mst_awaddr[o*32 +: 32];
            assign slv_wdata[gs*32 +: 32]  = mst_wdata[o*32 +: 32];
            assign slv_wstrb[gs*4 +: 4]    = mst_wstrb[o*4 +: 4];
            assign slv_awvalid[gs] = sw_busy[gs] & ~aw_done[o] & mst_awvalid[o];
            assign slv_wvalid[gs]  = sw_busy[gs] & ~w_done[o]  & mst_wvalid[o];
            assign slv_bready[gs]  = sw_busy[gs] & mst_bready[o];
        end
    endgenerate

    reg  [NM-1:0]    r_act;
    reg  [NM*SW-1:0] r_sel;
    reg  [NM-1:0]    ar_done;
    reg  [NM-1:0]    e_rvalid;
    reg  [NS-1:0]    sr_busy;
    reg  [NS*MW-1:0] sr_own;
    reg  [NS*MW-1:0] sr_last;

    wire [NS*NM-1:0] r_req;
    wire [NM-1:0]    r_err_req;
    reg  [NS*NM-1:0] r_gnt;

    generate
        for (gm = 0; gm < NM; gm = gm + 1) begin : g_rreq
            assign r_err_req[gm] = mst_arvalid[gm] & ~r_act[gm] &
                                   (ar_dec[gm*SW +: SW] == NS);
            for (gs = 0; gs < NS; gs = gs + 1) begin : g_s
                assign r_req[gs*NM + gm] = mst_arvalid[gm] & ~r_act[gm] & ~sr_busy[gs] &
                                           (ar_dec[gm*SW +: SW] == gs);
            end
        end
    endgenerate

    integer bi, bk, bm;
    reg     bf;
    always @* begin
        r_gnt = {NS*NM{1'b0}};
        for (bi = 0; bi < NS; bi = bi + 1) begin
            bf = 1'b0;
            for (bk = 1; bk <= NM; bk = bk + 1) begin
                bm = (sr_last[bi*MW +: MW] + bk) % NM;
                if (!bf && r_req[bi*NM + bm]) begin
                    r_gnt[bi*NM + bm] = 1'b1;
                    bf = 1'b1;
                end
            end
        end
    end

    integer ri, rn;
    always @(posedge clk) begin
        if (!resetn) begin
            r_act    <= {NM{1'b0}};
            r_sel    <= {NM*SW{1'b0}};
            ar_done  <= {NM{1'b0}};
            e_rvalid <= {NM{1'b0}};
            sr_busy  <= {NS{1'b0}};
            sr_own   <= {NS*MW{1'b0}};
            for (ri = 0; ri < NS; ri = ri + 1)
                sr_last[ri*MW +: MW] <= NM - 1;
        end else begin
            for (rn = 0; rn < NM; rn = rn + 1) begin
                if (mst_arvalid[rn] & mst_arready[rn]) ar_done[rn] <= 1'b1;

                if (r_act[rn] & (r_sel[rn*SW +: SW] == NS) & ~e_rvalid[rn] &
                    (ar_done[rn] | (mst_arvalid[rn] & mst_arready[rn])))
                    e_rvalid[rn] <= 1'b1;

                if (mst_rvalid[rn] & mst_rready[rn]) begin
                    r_act[rn]    <= 1'b0;
                    ar_done[rn]  <= 1'b0;
                    e_rvalid[rn] <= 1'b0;
                    if (r_sel[rn*SW +: SW] != NS)
                        sr_busy[r_sel[rn*SW +: SW]] <= 1'b0;
                end

                if (r_err_req[rn]) begin
                    r_act[rn]          <= 1'b1;
                    r_sel[rn*SW +: SW] <= NS;
                end
            end

            for (ri = 0; ri < NS; ri = ri + 1)
                for (rn = 0; rn < NM; rn = rn + 1)
                    if (r_gnt[ri*NM + rn]) begin
                        sr_busy[ri]          <= 1'b1;
                        sr_own[ri*MW +: MW]  <= rn;
                        sr_last[ri*MW +: MW] <= rn;
                        r_act[rn]            <= 1'b1;
                        r_sel[rn*SW +: SW]   <= ri;
                    end
        end
    end

    generate
        for (gm = 0; gm < NM; gm = gm + 1) begin : g_rm
            wire [SW-1:0] rs = r_sel[gm*SW +: SW];
            wire          re = (rs == NS);
            assign mst_arready[gm] = r_act[gm] & ~ar_done[gm] & (re ? 1'b1 : slv_arready[rs]);
            assign mst_rvalid[gm]  = r_act[gm] & (re ? e_rvalid[gm] : slv_rvalid[rs]);
            assign mst_rdata[gm*32 +: 32] = re ? 32'hDEAD_BEEF : slv_rdata[rs*32 +: 32];
            assign mst_rresp[gm*2 +: 2]   = re ? 2'b11         : slv_rresp[rs*2 +: 2];
        end
    endgenerate

    generate
        for (gs = 0; gs < NS; gs = gs + 1) begin : g_rs
            wire [MW-1:0] o = sr_own[gs*MW +: MW];
            assign slv_araddr[gs*32 +: 32] = mst_araddr[o*32 +: 32];
            assign slv_arvalid[gs] = sr_busy[gs] & ~ar_done[o] & mst_arvalid[o];
            assign slv_rready[gs]  = sr_busy[gs] & mst_rready[o];
        end
    endgenerate

endmodule