module UartFrameRX #(
    parameter [31:0] baud_rate = 32'd921600
)(
    input  wire        clk_50M,
    input  wire        rst_n,
    input  wire        RX,
    
    output reg [23:0]  data_frame, // 解析出的有效数据 [23:8]是值, [7:0]是地址
    output reg         irq         // 成功接收完整一帧的脉冲
);

    wire [7:0] data_byte;
    wire       byte_irq;

    UartByteRX #(
        .baud_rate(baud_rate)
    ) UartByteRX_inst (
        .clk_50M   (clk_50M),
        .rst_n     (rst_n),
        .RX        (RX),
        .data_byte (data_byte),
        .irq       (byte_irq)
    );

    reg [47:0] frame_shift;
    reg [2:0]  byte_count;
    reg        irq_reg;

    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) begin
            frame_shift     <= 48'd0;
            byte_count      <= 3'd0;
            data_frame     <= 24'd0;
            irq_reg        <= 1'b0;
            irq            <= 1'b0;
        end 
        else begin
            irq <= irq_reg; 
            irq_reg <= 1'b0;

            if (byte_irq) begin
                frame_shift <= {frame_shift[39:0], data_byte};

                if (byte_count < 3'd6) begin
                    byte_count <= byte_count + 1'b1;
                end

                // 协议固定为 6 字节：
                // [数据高8位][数据低8位][地址][0xFF][0xFF][0xFF]
                // 只有在至少收满 6 个字节后，才认可帧尾 0xFF 0xFF 0xFF。
                if ((byte_count >= 3'd5) &&
                    (frame_shift[15:0] == 16'hffff) &&
                    (data_byte == 8'hff)) begin
                    data_frame <= frame_shift[39:16];
                    irq_reg    <= 1'b1;

                    // 成功解析一帧后清空窗口，避免把旧帧尾带到下一帧。
                    frame_shift <= 48'd0;
                    byte_count  <= 3'd0;
                end
            end
        end
    end
endmodule
