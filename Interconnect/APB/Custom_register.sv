
module Custom_register #(
    parameter int ADDR_WIDTH = 12,
    parameter int DATA_WIDTH = 32
)(
    input  logic clk, rst_n,
    input  logic [ADDR_WIDTH-1:0] addr,
    input  logic [DATA_WIDTH-1:0] wdata,
    input  logic [DATA_WIDTH/8-1:0] strb,
    input  logic en, w_en,
    output logic reg_done,
    output logic [DATA_WIDTH-1:0] rdata
);
    logic [7:0] regs [2**(ADDR_WIDTH-1)] ;
    logic [7:0] slow_regs [2**(ADDR_WIDTH-1)] ;
    logic slow_regs_en [2**(ADDR_WIDTH-1)] ;

    logic [10:0] counter ;
    always_ff @(posedge clk, negedge rst_n) begin
        if(!rst_n) counter <= 'b0 ;
        else begin
            if(slow_regs_en[addr[ADDR_WIDTH-2:0]]) counter <= 'b0 ;
            else if(en & addr[ADDR_WIDTH-1])
                counter <= counter +1 ;
        end
    end
    genvar i ;
    generate;
        for(i=1 ; i <= 1<<(ADDR_WIDTH-1) ; i++)
        begin : g_en
            assign slow_regs_en[i-1] = (counter == i) ;
        end
    endgenerate

    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            for(int i=0 ; i < 1<<(ADDR_WIDTH-1) ; i++) begin
                regs[i] <= 'b0 ;
                slow_regs[i] <= 'b0 ;
            end
        end
        else begin
             if(w_en & !addr[ADDR_WIDTH-1]) begin
                for(int i=0 ; i< DATA_WIDTH/8 ; i++) begin
                    if(strb[i])
                        regs[addr + i] <= wdata[i*8 +: 8] ;
                end
            end
            if(slow_regs_en[addr[ADDR_WIDTH-2:0]]) begin
                for(int i=0 ; i<DATA_WIDTH/8 ; i++) begin
                    if(strb[i])
                        slow_regs[addr[ADDR_WIDTH-2:0]+i] <= wdata[i*8 +: 8] ;
                end
            end
        end
    end

    always_comb begin
        reg_done = 1'b0 ;
        rdata = 'b0 ;
        if(en) begin
            if(!addr[ADDR_WIDTH-1]) begin
                if(!w_en) rdata = {regs[addr+3], regs[addr+2], regs[addr+1], regs[addr]} ;
                reg_done = 1'b1 ;
            end
            else begin
                if(slow_regs_en[addr[ADDR_WIDTH-2:0]]) begin
                    if(!w_en) rdata = {slow_regs[addr[ADDR_WIDTH-2:0]+3],
                                        slow_regs[addr[ADDR_WIDTH-2:0]+2],
                                        slow_regs[addr[ADDR_WIDTH-2:0]+1],
                                        slow_regs[addr[ADDR_WIDTH-2:0]]} ;
                    reg_done = 1'b1 ;
                end
            end
        end
    end
endmodule
