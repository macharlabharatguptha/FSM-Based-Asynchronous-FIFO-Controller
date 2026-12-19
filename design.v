module fifo_controller (
    input  wire        clkA,
    input  wire        clkB,
    input  wire        rst,
    output reg  [7:0]  wr_data,
    output wire [7:0]  rd_data,
    output reg         wr_en,
    output reg         rd_en,
    output wire        full,
    output wire        empty,
    output reg  [7:0]  received_data,
    output reg  [7:0]  expected_data,
    output reg  [31:0] error_count
);

    wire rd_valid;

    // Instantiate the Asynchronous FIFO
    async_fifo u_fifo (
        .clkA     (clkA),
        .clkB     (clkB),
        .rst      (rst),
        .wr_en    (wr_en),
        .rd_en    (rd_en),
        .wr_data  (wr_data),
        .rd_data  (rd_data),
        .full     (full),
        .empty    (empty),
        .rd_valid (rd_valid)
    );

    // Write Domain (clkA): Generate 0x00, 0x01, 0x02, 0x03
    reg [1:0] wr_seq;

    always @(posedge clkA or posedge rst) begin
        if (rst) begin
            wr_en   <= 1'b0;
            wr_seq  <= 2'd0;
            wr_data <= 8'h00;
        end else begin
            if (!full) begin
                wr_en   <= 1'b1;
                wr_data <= {6'd0, wr_seq};
                wr_seq  <= wr_seq + 2'd1;
            end else begin
                wr_en   <= 1'b0;
            end
        end
    end

    // Read Domain (clkB): Read when !empty & Verify Sequence
    reg [1:0] exp_seq;

    always @(posedge clkB or posedge rst) begin
        if (rst) begin
            rd_en         <= 1'b0;
            exp_seq       <= 2'd0;
            expected_data <= 8'h00;
            received_data <= 8'h00;
            error_count   <= 32'd0;
        end else begin
            rd_en <= !empty;

            if (rd_valid) begin
                received_data <= rd_data;
                expected_data <= {6'd0, exp_seq};

                if (rd_data !== {6'd0, exp_seq}) begin
                    error_count <= error_count + 32'd1;
                end

                exp_seq <= exp_seq + 2'd1;
            end
        end
    end

endmodule

module async_fifo (
    input  wire       clkA,
    input  wire       clkB,
    input  wire       rst,
    input  wire       wr_en,
    input  wire       rd_en,
    input  wire [7:0] wr_data,
    output reg  [7:0] rd_data,
    output reg        full,
    output reg        empty,
    output reg        rd_valid
);

    parameter DEPTH = 64;
    parameter ADDR  = 6;
    parameter PTR   = 7;

    reg [7:0] mem [0:DEPTH-1];

    reg [PTR-1:0] wbin, rbin;
    reg [PTR-1:0] wgray, rgray;
    reg [PTR-1:0] wgray_next, rgray_next;

    reg [PTR-1:0] rgray_sync1, rgray_sync2;
    reg [PTR-1:0] wgray_sync1, wgray_sync2;

    // Binary to Gray conversion
    function [PTR-1:0] bin2gray;
        input [PTR-1:0] binary;
        begin
            bin2gray = (binary >> 1) ^ binary;
        end
    endfunction

    // Next pointer calculation
    always @(*) begin
        wgray_next = bin2gray( wbin + ((wr_en && !full)  ? 1'b1 : 1'b0) );
        rgray_next = bin2gray( rbin + ((rd_en && !empty) ? 1'b1 : 1'b0) );
    end

    // Synchronize read pointer into write clock domain
    always @(posedge clkA or posedge rst) begin
        if (rst) begin
            rgray_sync1 <= 0;
            rgray_sync2 <= 0;
        end else begin
            rgray_sync1 <= rgray;
            rgray_sync2 <= rgray_sync1;
        end
    end

    // Synchronize write pointer into read clock domain
    always @(posedge clkB or posedge rst) begin
        if (rst) begin
            wgray_sync1 <= 0;
            wgray_sync2 <= 0;
        end else begin
            wgray_sync1 <= wgray;
            wgray_sync2 <= wgray_sync1;
        end
    end

    // WRITE POINTER and FIFO memory
    always @(posedge clkA or posedge rst) begin
        if (rst) begin
            wbin  <= 0;
            wgray <= 0;
            full  <= 0;
        end else begin
            if (wr_en && !full) begin
                mem[wbin[ADDR-1:0]] <= wr_data;
                wbin  <= wbin + 1'b1;
                wgray <= wgray_next;
            end
            full <= (wgray_next == {~rgray_sync2[PTR-1:PTR-2], rgray_sync2[PTR-3:0]});
        end
    end

    // READ POINTER and FIFO output
    always @(posedge clkB or posedge rst) begin
        if (rst) begin
            rbin     <= 0;
            rgray    <= 0;
            empty    <= 1;
            rd_data  <= 0;
            rd_valid <= 0;
        end else begin
            rd_valid <= 0;
            if (rd_en && !empty) begin
                rd_data  <= mem[rbin[ADDR-1:0]];
                rbin     <= rbin + 1'b1;
                rgray    <= rgray_next;
                rd_valid <= 1;
            end
            empty <= (rgray_next == wgray_sync2);
        end
    end

endmodule
