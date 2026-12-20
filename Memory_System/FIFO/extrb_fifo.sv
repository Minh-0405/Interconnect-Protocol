
module extrb_fifo #(
    parameter int FD = 8, // Fifo depth
    parameter int DW = 32 // Data width
)(
    input logic clk, rst_n,
    input  logic fifo_wen,
    input  logic [DW-1:0] fifo_wdata,
    input  logic fifo_ren,
    output logic [DW-1:0] fifo_rdata,
    output logic fifo_full,
    output logic fifo_empty,

    // Warning flags
    input  logic [FD-1:0] AF_TH,
    input  logic [FD-1:0] EE_TH,
    output logic almost_full,
    output logic early_empty,

    // Error flags
    output logic ovf_err,
    output logic unf_err
);
    logic [DW-1:0] fifo [FD] ;

    localparam int PW = $clog2(FD) ; // Pointer width
    logic [PW:0] wptr, rptr ;

    assign fifo_full =  (wptr[PW-1:0] == rptr[PW-1:0]) && (wptr[PW] != rptr[PW]);
    assign fifo_empty = (wptr == rptr) ;
    assign ovf_err = (fifo_wen && fifo_full) ;
    assign unf_err = (fifo_ren && fifo_empty) ;

    always_comb begin
        unique case(wptr[PW] ^ rptr[PW])
            1'b0: begin
                almost_full = (wptr - rptr >= AF_TH) ;
                early_empty = (wptr - rptr <= EE_TH) ;
            end
            1'b1: begin
                almost_full = (wptr - (FD-rptr[PW-1:0]) >= AF_TH) ;
                early_empty = (wptr - (FD-rptr[PW-1:0]) <= EE_TH) ;
            end
            default: ;
        endcase
    end

    // write pointer
    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) wptr <= 'b0 ;
        else if(fifo_wen && !fifo_full) wptr <= wptr + 1 ;
    end

    // read pointer
    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) rptr <= 'b0 ;
        else if(fifo_ren && !fifo_empty) rptr <= rptr + 1 ;
    end

    always_ff @(posedge clk) begin
        if(fifo_wen && !fifo_full) fifo[wptr] <= fifo_wdata ;
    end
    assign fifo_rdata = (fifo_ren)? fifo[rptr] : 'b0 ;
endmodule
