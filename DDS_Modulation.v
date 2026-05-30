module DDS_Modulation (
    input  wire        clk_50M,
    input  wire        rst_n,
    input  wire [31:0] fre_c,
    input  wire [31:0] fre_m,
    input  wire [1:0]  mod_type,
    input  wire [15:0] fm_dev_hz,
    input  wire [15:0] am_depth,
    output reg  [15:0] signal_out
);

    localparam [24:0] PHASE_STEP_SCALE = 25'd22517998;
    localparam [15:0] FM_DEV_MAX_HZ    = 16'd10000;

    wire [31:0] actual_fre_c = (fre_c == 32'd0) ? 32'd2000 : fre_c;
    wire [31:0] actual_fre_m = (fre_m == 32'd0) ? 32'd1000 : fre_m;

    wire [15:0] actual_fm_dev_hz = (fm_dev_hz > FM_DEV_MAX_HZ) ? FM_DEV_MAX_HZ : fm_dev_hz;

    wire [48:0] temp_m = actual_fre_m * PHASE_STEP_SCALE;
    wire [31:0] step_m = temp_m[48:18];

    reg  [31:0] phase_m;
    wire [15:0] sin_u_m;

    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) begin
            phase_m <= 32'd0;
        end else begin
            phase_m <= phase_m + step_m;
        end
    end

    rom_sin rom_mod_inst (
        .address (phase_m[31:20]),
        .clock   (clk_50M),
        .q       (sin_u_m)
    );

    wire signed [16:0] mod_signed = $signed({1'b0, sin_u_m}) - 17'sd32768;

    wire [48:0] temp_c = actual_fre_c * PHASE_STEP_SCALE;
    wire [31:0] step_c_base = temp_c[48:18];

    wire [31:0] actual_fm_dev = {16'd0, actual_fm_dev_hz};
    wire [48:0] temp_fm_dev = actual_fm_dev * PHASE_STEP_SCALE;
    wire [31:0] step_fm_dev = temp_fm_dev[48:18];

    wire signed [32:0] step_fm_dev_signed = $signed({1'b0, step_fm_dev});
    wire signed [49:0] fm_offset_mult = mod_signed * step_fm_dev_signed;
    wire signed [34:0] fm_offset = fm_offset_mult >>> 15;
    wire signed [34:0] step_c_sum = $signed({3'b000, step_c_base}) + fm_offset;
    wire [31:0] step_c_fm = step_c_sum[34] ? 32'd0 : step_c_sum[31:0];
    wire [31:0] step_c_final = (mod_type == 2'b10) ? step_c_fm : step_c_base;

    reg  [31:0] phase_c;
    wire [15:0] sin_u_c;

    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) begin
            phase_c <= 32'd0;
        end else begin
            phase_c <= phase_c + step_c_final;
        end
    end

    rom_sin rom_carrier_inst (
        .address (phase_c[31:20]),
        .clock   (clk_50M),
        .q       (sin_u_c)
    );

    wire signed [16:0] carrier_signed = $signed({1'b0, sin_u_c}) - 17'sd32768;
    wire [15:0] cw_fm_unsigned_out = sin_u_c;

    wire signed [32:0] depth_mult = mod_signed * $signed({1'b0, am_depth});
    wire signed [16:0] am_term_signed = depth_mult >>> 15;
    wire [16:0] am_envelope = 17'd32768 + am_term_signed;

    // AM ???? 6 dB ?????? ma=100% ?????
    wire signed [16:0] am_carrier_base = carrier_signed >>> 1;
    wire signed [33:0] am_mult = am_carrier_base * $signed({1'b0, am_envelope});
    wire signed [16:0] am_signed = am_mult >>> 15;
    wire [15:0] am_unsigned_out = am_signed + 17'sd32768;

    always @(*) begin
        case (mod_type)
            2'b00: signal_out = cw_fm_unsigned_out;
            2'b01: signal_out = am_unsigned_out;
            2'b10: signal_out = cw_fm_unsigned_out;
            default: signal_out = cw_fm_unsigned_out;
        endcase
    end
endmodule
