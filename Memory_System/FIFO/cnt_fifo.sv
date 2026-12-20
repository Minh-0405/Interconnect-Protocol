
module cnt_fifo #(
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
    input  logic [$clog2(FD)-1:0] AF_TH,
    input  logic [$clog2(FD)-1:0] EE_TH,
    output logic almost_full,
    output logic early_empty,

    // Error flags
    output logic ovf_err,
    output logic unf_err
);
    logic [DW-1:0] fifo [FD] ;

    localparam int PW = $clog2(FD) ; // Pointer width
    logic [PW-1:0] wptr, rptr ;
    logic [PW:0] cnt ;

    assign fifo_full = (cnt == FD) ;
    assign fifo_empty = (cnt == 0) ;
    assign almost_full = (cnt >= AF_TH) ;
    assign early_empty = (cnt <= EE_TH) ;
    assign ovf_err = (fifo_wen && cnt == FD) ;
    assign unf_err = (fifo_ren && cnt == 0) ;

    // counter
    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) cnt <= 'b0 ;
        else if(fifo_wen && !fifo_ren && !fifo_full) cnt <= cnt + 1 ;
        else if(!fifo_wen && fifo_ren && !fifo_empty) cnt <= cnt - 1 ;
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
    assign fifo_rdata = (fifo_ren && !fifo_empty)? fifo[rptr] : 'b0 ;
endmodule
