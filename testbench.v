module tb_async_fifo;
    reg         clkA, clkB, rst;
    wire [7:0]  wr_data;
    wire [7:0]  rd_data;
    wire        wr_en, rd_en;
    wire        full, empty;
    wire [7:0]  received_data;
    wire [7:0]  expected_data;
    wire [31:0] error_count;
    // Clock generation (100 MHz)
    always #5 clkA = ~clkA;
    always #5 clkB = ~clkB;
  
    fifo_controller DUT (.clkA(clkA),.clkB(clkB),.rst(rst),.wr_data(wr_data),.rd_data (rd_data),.wr_en(wr_en),.rd_en(rd_en),.full(full),.empty(empty),.received_data(received_data),.expected_data (expected_data),.error_count(error_count));
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_async_fifo);
        clkA = 0;
        clkB = 0;
        rst  = 1;
        #20 rst = 0;
        #1000 $finish;
    end
    initial begin
        $monitor("TIME=%0t | CLK_A=%b | CLK_B=%b | RESET=%b | WE=%b | RE=%b | WR_DATA=%h | RD_DATA=%h | FULL=%b | EMPTY=%b | RECEIVED=%h | EXPECTED=%h | ERRORS=%d",
                 $time, clkA, clkB, rst, wr_en, rd_en, wr_data, rd_data, full, empty, received_data, expected_data, error_count);
    end
initial begin
  $dumpfile("dump.vcd");
  $dumpvars;
end
endmodule
