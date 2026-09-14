
interface apb_if #(
    parameter int ADDR_WIDTH = 12,
    parameter int DATA_WIDTH = 32
)();
    logic psel ;
    logic penable ;
    logic pwrite ;
    logic [ADDR_WIDTH-1:0] paddr ;
    logic [DATA_WIDTH-1:0] pwdata ;
    logic [DATA_WIDTH/8-1:0] pstrb ;
    logic [DATA_WIDTH-1:0] prdata ;
    logic pready ;
    logic pslverr ;

    modport master(
        output psel, penable, pwrite, paddr, pwdata, pstrb,
        input prdata, pready, pslverr
    );

    modport slave(
        input psel, penable, pwrite, paddr, pwdata, pstrb,
        output prdata, pready, pslverr
    );
endinterface

module APB_Master #(
    parameter int ADDR_WIDTH = 12,
    parameter int DATA_WIDTH = 32
)
(
    input  logic clk, rst_n,
    input  logic cmd_vld,
    input  logic cmd_write,
    input  logic cmd_mode,
    input  logic [3:0] cmd_len,
    output logic ack,
    output logic done,
    input  logic [ADDR_WIDTH-1:0] cmd_addr,
    input  logic [DATA_WIDTH-1:0] cmd_wdata,
    input  logic [DATA_WIDTH/8-1:0] cmd_strb,
    output logic [DATA_WIDTH-1:0] cmd_rdata,
    apb_if.master apb_m
);
    typedef enum logic [2:0] {
        IDLE = 3'b001,
        SETUP = 3'b010,
        ACCESS = 3'b100
    } state_t ;
    state_t state, next_state ;

    logic [3:0] counter ;
    always_comb begin
        next_state = state ;
        unique case(state)
            IDLE: begin
                if(!done & cmd_vld) next_state = SETUP ;
                else next_state = state ;
            end
            SETUP: next_state = ACCESS ;
            ACCESS: begin
                if(!apb_m.pready) next_state = state ;
                else if(cmd_mode & (counter != (cmd_len+1)))
                    next_state = SETUP ;
                else
                    next_state = IDLE ;
            end
            default: ;
        endcase
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            state <= IDLE ;
            apb_m.psel <= 1'b0 ;
            apb_m.penable <= 1'b0 ;
            ack <= 1'b0 ;
            done <= 1'b0 ;
        end
        else begin
            state <= next_state ;
            unique case(next_state)
                IDLE: begin
                    apb_m.psel <= 1'b0 ;
                    apb_m.penable <= 1'b0 ;
                    counter <= 'b0 ;
                    ack <= 1'b0 ;
                    done <= 1'b0 ;
                end
                SETUP: begin
                    ack <= 1'b0 ;
                    apb_m.psel <= 1'b1 ;
                    apb_m.penable <= 1'b0 ;
                    apb_m.paddr <= (cmd_addr + (counter << 2)) ;
                    apb_m.pwrite <= cmd_write ;
                    apb_m.pwdata <= cmd_wdata ;
                    apb_m.pstrb <= cmd_strb ;
                    counter <= counter + 1 ;
                end
                ACCESS: begin
                    apb_m.penable <=  1'b1 ;
                end
                default: ;
            endcase
            ack <= (apb_m.pready & state == ACCESS) ;
            done <= (state == ACCESS & next_state == IDLE) ;
            if(apb_m.pready & !cmd_write) cmd_rdata <= apb_m.prdata ;
        end
    end
endmodule

module APB_Slave #(
    parameter int ADDR_WIDTH = 12,
    parameter int DATA_WIDTH = 32
)
(
    input  logic clk, rst_n,
    apb_if.slave apb_s,
    output logic en, w_en,
    output logic [DATA_WIDTH-1:0] wdata,
    output logic [DATA_WIDTH/8-1:0] strb,
    output logic [ADDR_WIDTH-1:0] addr,
    input  logic [DATA_WIDTH-1:0] rdata,
    input  logic reg_done
);
    assign en = apb_s.penable ;
    assign w_en = apb_s.penable & apb_s.pwrite ;
    assign wdata = apb_s.psel? apb_s.pwdata : 'b0 ;
    assign strb = apb_s.psel?  apb_s.pstrb : 'b0 ;
    assign addr = apb_s.psel? apb_s.paddr : 'b0 ;
    assign apb_s.prdata = (apb_s.penable & reg_done)? rdata : 'b0 ;
    assign apb_s.pready = !(apb_s.penable & !reg_done) ;
endmodule
