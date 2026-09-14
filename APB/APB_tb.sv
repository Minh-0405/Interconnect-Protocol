`timescale 1ns/1ps

module APB_tb();
    localparam int ADDR = 12 ;
    localparam int DATA = 32 ;

    logic clk, rst_n ;
    logic cmd_vld, cmd_write, cmd_mode ;
    logic [3:0] cmd_len ;
    logic ack, done ;
    logic [ADDR-1:0] cmd_addr ;
    logic [DATA-1:0] cmd_wdata ;
    logic [DATA-1:0] cmd_rdata ;
    logic [DATA/8-1:0] cmd_strb ;
    apb_if #(.ADDR_WIDTH(ADDR),
            .DATA_WIDTH(DATA)
    ) if_bus() ;
    // apb-reg if
    logic en, w_en ;
    logic [DATA-1:0] wdata ;
    logic [DATA/8-1:0] strb ;
    logic [ADDR-1:0] addr ;
    logic reg_done ;
    logic [DATA-1:0] rdata ;

    APB_Master #(
        .ADDR_WIDTH(ADDR),
        .DATA_WIDTH(DATA)
    ) master (

        .clk(clk),
        .rst_n(rst_n),
        .cmd_vld(cmd_vld),
        .cmd_write(cmd_write),
        .cmd_mode(cmd_mode),
        .cmd_len(cmd_len),
        .ack(ack),
        .done(done),
        .cmd_addr(cmd_addr),
        .cmd_wdata(cmd_wdata),
        .cmd_rdata(cmd_rdata),
        .cmd_strb(cmd_strb),
        .apb_m(if_bus.master)
    );

    APB_Slave #(
        .ADDR_WIDTH(ADDR),
        .DATA_WIDTH(DATA)
    ) slave (
        .clk(clk),
        .rst_n(rst_n),
        .apb_s(if_bus.slave),
        .en(en),
        .w_en(w_en),
        .wdata(wdata),
        .strb(strb),
        .addr(addr),
        .rdata(rdata),
        .reg_done(reg_done)
    );

    Custom_register #(
        .ADDR_WIDTH(ADDR),
        .DATA_WIDTH(DATA)
    ) reg_slave (
        .clk(clk),
        .rst_n(rst_n),
        .addr(addr),
        .wdata(wdata),
        .strb(strb),
        .en(en),
        .w_en(w_en),
        .reg_done(reg_done),
        .rdata(rdata)
    );



    task automatic clock(input int number) ;
        repeat(number) begin
            clk = 1'b1 ; #1 ;
            clk = 1'b0 ; #1 ;
        end
    endtask
    task automatic reset() ;
        rst_n = 1'b0 ; clock(2) ;
        rst_n = 1'b1 ;
    endtask

    initial begin
        #1ms ;
        $display("exceeded time limit, end simulation") ;
        $finish ;
    end

    initial begin
        // No wait state
        reset() ;
        // single write test
        cmd_vld = 1 ;
        cmd_write = 1 ;
        cmd_mode = 0 ;
        cmd_addr = 12'h4 ;
        cmd_wdata = 32'hABC ;
        cmd_strb = 4'b1111 ;
        clock(4) ;
        cmd_vld = 0 ;
        cmd_write = 0 ;
        clock(1) ;
        // burst write test
        cmd_vld = 1 ;
        cmd_write = 1 ;
        cmd_mode = 1 ;
        cmd_len = 4'd3 ;
        cmd_addr = 12'h4 ;
        cmd_wdata = 32'hCBA ;
        cmd_strb = 4'b1111 ;
        clock(10) ;
        cmd_vld = 0 ;
        cmd_write = 0 ;
        clock(1) ;
        // single read test
        cmd_vld = 1 ;
        cmd_write = 0 ;
        cmd_mode = 0 ;
        cmd_addr = 12'h4 ;
        clock(4) ;
        cmd_vld = 0 ;
        clock(1) ;
        // burst read test
        cmd_vld = 1 ;
        cmd_write = 0 ;
        cmd_mode = 1 ;
        cmd_len = 4'd2 ;
        cmd_addr = 12'h8 ;
        clock(8) ;
        cmd_vld = 0 ;
        cmd_write = 0 ;
        clock(2) ;

        // Wait state
        reset() ;
        // single write test
        cmd_vld = 1 ;
        cmd_write = 1 ;
        cmd_mode = 0 ;
        cmd_addr = 12'h804 ;
        cmd_wdata = 32'hABC ;
        cmd_strb = 4'b0001 ;
        clock(9) ;
        cmd_vld = 0 ;
        cmd_write = 0 ;
        clock(1) ;
        // burst write test
        cmd_vld = 1 ;
        cmd_write = 1 ;
        cmd_mode = 1 ;
        cmd_len = 4'd1 ;
        cmd_addr = 12'h800 ;
        cmd_wdata = 32'hCBA ;
        cmd_strb = 4'b1111 ;
        clock(12) ;
        cmd_vld = 0 ;
        cmd_write = 0 ;
        clock(1) ;
        // burst read test
        reg_slave.slow_regs[0] = 8'h44 ;
        reg_slave.slow_regs[4] = 8'h55 ;
        reg_slave.slow_regs[8] = 8'h66 ;
        cmd_vld = 1 ;
        cmd_write = 0 ;
        cmd_mode = 1 ;
        cmd_len = 4'd2 ;
        cmd_addr = 12'h800 ;
        clock(23) ;
        cmd_vld = 0 ;
        cmd_write = 0 ;
        clock(2) ;
        // end test
    end
endmodule
