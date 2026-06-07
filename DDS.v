module DDS(
    input  wire        clk_50M,
    input  wire        rst_n,
    input  wire        RX,
    output wire        dac904_clk,
    output wire [13:0] dac904_data,
    output wire        baseband_out
);

    wire [23:0] rx_frame;
    wire        rx_irq;

    UartFrameRX UartFrameRX_inst(
        .clk_50M    (clk_50M),
        .rst_n      (rst_n),
        .RX         (RX),
        .data_frame (rx_frame),
        .irq        (rx_irq)
    );

    wire [7:0]  ctrl_addr  = rx_frame[7:0];
    wire [15:0] ctrl_value = rx_frame[23:8];

    reg [31:0] dds_fre_c;
    reg [31:0] dds_fre_m;
    reg [2:0]  dds_mod_type;
    reg [15:0] dds_am_depth;
    reg [15:0] dds_fm_dev_hz;
    reg [15:0] dds_output_amp;

    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) begin
            dds_fre_c    <= 32'd2000;
            dds_fre_m    <= 32'd1000;
            dds_mod_type <= 3'd0;
            dds_am_depth <= 16'd16384;
            dds_fm_dev_hz <= 16'd5000;
            dds_output_amp <= 16'd32768;
        end else if (rx_irq) begin
            case (ctrl_addr)
                8'h01: dds_fre_c[15:0]  <= ctrl_value;
                8'h02: dds_fre_c[31:16] <= ctrl_value;
                8'h03: dds_mod_type     <= ctrl_value[2:0];
                8'h04: dds_am_depth     <= ctrl_value;
                8'h05: dds_fre_m[15:0]  <= ctrl_value;
                8'h06: dds_fre_m[31:16] <= ctrl_value;
                8'h07: dds_fm_dev_hz    <= ctrl_value;
                8'h08: dds_output_amp   <= ctrl_value;
                default: ;
            endcase
        end
    end

    wire [15:0] internal_signal;
    wire        baseband_bit;

    DDS_Modulation DDS_Modulation_inst(
        .clk_50M      (clk_50M),
        .rst_n        (rst_n),
        .fre_c        (dds_fre_c),
        .fre_m        (dds_fre_m),
        .mod_type     (dds_mod_type),
        .fm_dev_hz    (dds_fm_dev_hz),
        .am_depth     (dds_am_depth),
        .output_amp   (dds_output_amp),
        .signal_out   (internal_signal),
        .baseband_bit (baseband_bit)
    );

    assign dac904_data = internal_signal[15:2];
    assign dac904_clk  = clk_50M;
    assign baseband_out = baseband_bit;
endmodule
