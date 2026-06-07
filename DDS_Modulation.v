module DDS_Modulation (
    input  wire        clk_50M,
    input  wire        rst_n,
    input  wire [31:0] fre_c,
    input  wire [31:0] fre_m,
    input  wire [2:0]  mod_type,
    input  wire [15:0] fm_dev_hz,
    input  wire [15:0] am_depth,
    input  wire [15:0] output_amp,
    output wire [15:0] signal_out,
    output reg         baseband_bit
);

    localparam [24:0] PHASE_STEP_SCALE = 25'd22517998;
    localparam [15:0] FM_DEV_MAX_HZ    = 16'd10000;
    localparam [15:0] OUTPUT_AMP_MAX   = 16'd32768;
    localparam [31:0] KEYING_CARRIER_HZ = 32'd100000;
    localparam [12:0] SYMBOL_PERIOD     = 13'd5000;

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
    wire [31:0] step_c_final = (mod_type == 3'd2) ? step_c_fm : step_c_base;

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

    // AM is attenuated by 6 dB to avoid clipping when ma reaches 100%.
    wire signed [16:0] am_carrier_base = carrier_signed >>> 1;
    wire signed [33:0] am_mult = am_carrier_base * $signed({1'b0, am_envelope});
    wire signed [16:0] am_signed = am_mult >>> 15;
    wire [15:0] am_unsigned_out = am_signed + 17'sd32768;

    wire [48:0] temp_keying = KEYING_CARRIER_HZ * PHASE_STEP_SCALE;
    wire [31:0] step_keying = temp_keying[48:18];

    reg [31:0] phase_keying;
    wire [15:0] sin_u_keying;

    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) begin
            phase_keying <= 32'd0;
        end else begin
            phase_keying <= phase_keying + step_keying;
        end
    end

    rom_sin rom_keying_inst (
        .address (phase_keying[31:20]),
        .clock   (clk_50M),
        .q       (sin_u_keying)
    );

    reg [12:0] symbol_cnt;
    reg [14:0] prbs_lfsr;

    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) begin
            symbol_cnt   <= 13'd0;
            prbs_lfsr    <= 15'h4ACE;
            baseband_bit <= 1'b1;
        end else if (symbol_cnt == SYMBOL_PERIOD - 13'd1) begin
            symbol_cnt   <= 13'd0;
            baseband_bit <= prbs_lfsr[14];
            prbs_lfsr    <= {prbs_lfsr[13:0], prbs_lfsr[14] ^ prbs_lfsr[13]};
        end else begin
            symbol_cnt <= symbol_cnt + 1'b1;
        end
    end

    wire [15:0] ask_unsigned_out = baseband_bit ? sin_u_keying : 16'd32768;
    wire [15:0] psk_unsigned_out = baseband_bit ? (16'd65535 - sin_u_keying) : sin_u_keying;

    reg [15:0] signal_raw;

    always @(*) begin
        case (mod_type)
            3'd0: signal_raw = cw_fm_unsigned_out;
            3'd1: signal_raw = am_unsigned_out;
            3'd2: signal_raw = cw_fm_unsigned_out;
            3'd3: signal_raw = ask_unsigned_out;
            3'd4: signal_raw = psk_unsigned_out;
            default: signal_raw = cw_fm_unsigned_out;
        endcase
    end

    wire [15:0] actual_output_amp = (output_amp > OUTPUT_AMP_MAX) ? OUTPUT_AMP_MAX : output_amp;
    wire signed [16:0] raw_centered = $signed({1'b0, signal_raw}) - 17'sd32768;
    wire signed [33:0] amp_mult = raw_centered * $signed({1'b0, actual_output_amp});
    wire signed [16:0] scaled_centered = amp_mult >>> 15;
    wire signed [17:0] scaled_sum = 18'sd32768 + scaled_centered;

    assign signal_out = scaled_sum[15:0];
endmodule
