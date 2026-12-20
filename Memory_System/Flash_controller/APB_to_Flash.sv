interface apb_if #(
    parameter int AW = 12,
    parameter int DW = 32
) ();
    logic psel, penable, pwrite, pready, pslverr ;
    logic [AW-1:0] paddr ;
    logic [DW-1:0] pwdata, prdata ;
    logic [DW/8-1:0] pstrb ;

    modport master (
        input pready, pslverr, prdata,
        output psel, penable, pwrite, paddr, pwdata, pstrb
    ) ;
    modport slave (
        input psel, penable, pwrite, paddr, pwdata, pstrb,
        output pready, pslverr, prdata
    ) ;
endinterface

interface fls_if #(
    parameter int AW = 19,
    parameter int Q = 16
) ();
    logic fls_oe_n, fls_ce_n, fls_we_n, fls_byte_n, fls_ryby ;
    logic [AW-1:0] fls_a ;
    logic [Q-1:0] fls_d, fls_q, fls_q_oe ;

    modport controller (
        input fls_q, fls_ryby,
        output fls_a, fls_d, fls_q_oe, fls_ce_n, fls_oe_n, fls_we_n, fls_byte_n
    ) ;
    modport flash (
        input fls_a, fls_d, fls_q_oe, fls_ce_n, fls_oe_n, fls_we_n, fls_byte_n,
        output fls_q, fls_ryby
    ) ;
endinterface

module apb_slave #(
    parameter int AW = 12,
    parameter int DW = 32
) (
    apb_if.slave sif,

    input  logic clk,
    output logic r_start, w_start,
    output logic [AW-1:0] addr,
    output logic [DW-1:0] wdata,
    input  logic [DW-1:0] rdata,
    input  logic trans_done
);
    assign sif.pslverr = 'b0 ;
    assign addr = (sif.psel)? sif.paddr : 'b0 ;
    assign wdata = (sif.psel)? sif.pwdata : 'b0 ;
    assign r_start = (sif.penable & !sif.pwrite)? 1'b1 : 1'b0 ;
    assign w_start = sif.penable & sif.pwrite ;
    assign sif.pready = !sif.penable | trans_done ;
    assign sif.prdata = (sif.penable & trans_done)? rdata : 'b0 ;
endmodule

module fls_controller_wm #(
    parameter int APB_AW = 12,
    parameter int APB_DW = 32,
    parameter int FLS_AW = 19,
    parameter int FLS_Q = 16,
    parameter int TCE = 5,  // clk cycles
    parameter int TOE = 2   // clk cycles
) (
    input  logic clk, fls_reset_n,
    input  logic rstart, wstart,
    input  logic [APB_AW-1:0] addr,
    input  logic [APB_DW-1:0] wdata,
    output logic [APB_DW-1:0] rdata,
    output logic trans_done,

    // flash if
    fls_if.controller fif
) ;
    logic [APB_AW-3:0] a_index ;
    assign a_index = addr >> 2 ;

    typedef enum logic [2:0] {
        IDLE = 3'b001,
        R1 = 3'b010,
        R2 = 3'b100
    } state_t ;
    state_t state, next_state ;

    logic [$clog2(TCE):0] counter1, counter2 ;
    always_comb begin
        unique case(state)
            IDLE:   next_state = (rstart)? R1 : state ;
            R1:     next_state = (counter1 == TCE+1)? R2 : state ;
            R2:     next_state = (counter2 == TCE+2)? IDLE : state ;
            default: ;
        endcase
    end

    always_ff @(posedge clk, negedge fls_reset_n) begin
        if(!fls_reset_n) begin
            state <= IDLE ;
            counter1 <= 'b0 ;
            counter2 <= 'b0 ;
        end
        else state <= next_state ;

        unique case(next_state)
            IDLE: begin counter1<= 'b0 ; counter2 <= 'b0 ; end
            R1: counter1 <= counter1 + 1 ;
            R2: begin counter1 <= 7 ; counter2 <= counter2 + 1 ; end
        endcase
    end

    assign fif.fls_byte_n = 1'b1 ;
    assign fif.fls_ce_n = !((counter1 != 0) & (counter2 != TCE+2)) ;
    assign fif.fls_oe_n = !((counter1 > (TCE-TOE)) & (counter2 != TCE+2)) ;
    assign fif.fls_q_oe = {FLS_Q{!rstart}} ;
    always_comb begin
        unique case(state)
            R1: fif.fls_a = a_index << 1 ;
            R2: fif.fls_a = (a_index << 1) + 1 ;
            default: fif.fls_a = 'b0 ;
        endcase
    end

    always_ff @(posedge clk) begin
        if(counter1 == TCE+1) begin
            rdata[15:0] <= fif.fls_q ;
        end
        if(counter2 == TCE+1) begin
            rdata[31:16] <= fif.fls_q ;
            trans_done <= 1'b1 ;
        end
        else trans_done <= 1'b0 ;
    end

    assign fif.fls_we_n = 1'b1 ;
endmodule
