module UartByteRX #(
    parameter [31:0] baud_rate = 32'd921600, // 波特率，默认与 UartFrameRX 保持一致
    parameter [31:0] CLK_FREQ  = 32'd50_000_000 // 系统时钟 50MHz
)(
    input  wire       clk_50M,
    input  wire       rst_n,
    input  wire       RX,
    
    output reg [7:0]  data_byte,
    output reg        irq        // 接收完成一个字节的单时钟周期脉冲
);

    localparam BPS_CNT      = CLK_FREQ / baud_rate;
    localparam HALF_BPS_CNT = BPS_CNT / 2;
    
    reg        rx_d0, rx_d1, rx_d2;
    wire       rx_fall;
    reg [15:0] clk_cnt;
    reg [3:0]  bit_cnt;
    reg        rx_busy;
    reg [7:0]  rx_temp;

    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) {rx_d2, rx_d1, rx_d0} <= 3'b111;
        else        {rx_d2, rx_d1, rx_d0} <= {rx_d1, rx_d0, RX};
    end
    assign rx_fall = rx_d2 & ~rx_d1;

    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) begin
            clk_cnt   <= 16'd0;
            bit_cnt   <= 4'd0;
            rx_busy   <= 1'b0;
            rx_temp   <= 8'd0;
            data_byte <= 8'd0;
            irq       <= 1'b0;
        end else begin
            irq <= 1'b0;

            if (!rx_busy) begin
                clk_cnt <= 16'd0;
                bit_cnt <= 4'd0;

                if (rx_fall) begin
                    rx_busy <= 1'b1;
                end
            end else begin
                if (clk_cnt < BPS_CNT - 1) begin
                    clk_cnt <= clk_cnt + 1'b1;
                end else begin
                    clk_cnt <= 16'd0;
                    bit_cnt <= bit_cnt + 1'b1;
                end

                if (clk_cnt == HALF_BPS_CNT) begin
                    case (bit_cnt)
                        4'd0: begin
                            // Start bit must still be low at its midpoint.
                            if (rx_d2 != 1'b0) begin
                                rx_busy <= 1'b0;
                                clk_cnt <= 16'd0;
                                bit_cnt <= 4'd0;
                            end
                        end
                        4'd1: rx_temp[0] <= rx_d2;
                        4'd2: rx_temp[1] <= rx_d2;
                        4'd3: rx_temp[2] <= rx_d2;
                        4'd4: rx_temp[3] <= rx_d2;
                        4'd5: rx_temp[4] <= rx_d2;
                        4'd6: rx_temp[5] <= rx_d2;
                        4'd7: rx_temp[6] <= rx_d2;
                        4'd8: rx_temp[7] <= rx_d2;
                        4'd9: begin
                            rx_busy <= 1'b0;
                            clk_cnt <= 16'd0;
                            bit_cnt <= 4'd0;

                            // Only accept the byte when the stop bit is valid.
                            if (rx_d2 == 1'b1) begin
                                data_byte <= rx_temp;
                                irq       <= 1'b1;
                            end
                        end
                        default: ;
                    endcase
                end
            end
        end
    end
endmodule
