module DDS_Modulation (
    input  wire        clk_50M,      
    input  wire        rst_n,        
    
    input  wire [31:0] fre_c,        // 外部输入的载波频率
    input  wire [31:0] fre_m,        // 外部输入的调制频率
    input  wire [1:0]  mod_type,     // 模式选择: 00=CW, 01=AM, 10=FM
    
    input  wire [15:0] fm_dev_coeff, // FM 频偏系数
    input  wire [15:0] am_depth,     // AM 调制度
    
    output reg  [15:0] signal_out    // 输出波形数据
);

    // =========================================================================
    // 【新增】：默认频率保底逻辑
    // 如果外部没有输入(默认为0)，则强制使用 2000Hz 作为默认频率
    // =========================================================================
    wire [31:0] actual_fre_c = (fre_c == 32'd0) ? 32'd2000 : fre_c;
    wire [31:0] actual_fre_m = (fre_m == 32'd0) ? 32'd2000 : fre_m;

    // 1. 调制信号 (Passenger)
    // 【修改】：这里把原来的 fre_m 换成了 actual_fre_m
    wire [48:0] temp_m = actual_fre_m * 25'd22517998; 
    wire [31:0] step_m = temp_m[48:18];
    
    reg  [31:0] phase_m;
    wire [15:0] sin_u_m; 
    
    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) phase_m <= 32'd0;
        else        phase_m <= phase_m + step_m;
    end

    rom_sin rom_mod_inst (
        .address ( phase_m[31:20] ),
        .clock   ( clk_50M        ),
        .q       ( sin_u_m        )
    );

    wire signed [16:0] mod_signed = $signed({1'b0, sin_u_m}) - 17'sd32768;

    // 2. 载波信号 (Carrier) & FM 相位累加
    // 【修改】：这里把原来的 fre_c 换成了 actual_fre_c
    wire [48:0] temp_c = actual_fre_c * 25'd22517998;
    wire [31:0] step_c_base = temp_c[48:18]; 
    
    wire signed [31:0] fm_offset = mod_signed * $signed({1'b0, fm_dev_coeff});
    wire [31:0] step_c_final = (mod_type == 2'b10) ? (step_c_base + fm_offset) : step_c_base;

    reg  [31:0] phase_c;
    wire [15:0] sin_u_c; 
    
    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) phase_c <= 32'd0;
        else        phase_c <= phase_c + step_c_final; 
    end

    rom_sin rom_carrier_inst (
        .address ( phase_c[31:20] ),
        .clock   ( clk_50M        ),
        .q       ( sin_u_c        )
    );
	 // ... 前面的载波和调制波产生逻辑保持不变 ...
    wire signed [16:0] carrier_signed = $signed({1'b0, sin_u_c}) - 17'sd32768;

    // =========================================================================
    // 【新增】全局波幅控制 (乘法缩放)
    // =========================================================================
    // 1. 将有符号的载波乘以幅度系数 am_depth (假设输入范围 0 ~ 32768，32768为满量程)
    wire signed [32:0] scaled_carrier = carrier_signed * $signed({1'b0, am_depth});
    
    // 2. 将结果右移 15 位 (相当于除以 32768)，恢复到原始的 16 位有符号量级
    wire signed [16:0] final_carrier_signed = scaled_carrier[31:15];
    
    // 3. 加上直流偏置 32768，转换回给 DAC 使用的无符号数
    wire [15:0] cw_fm_unsigned_out = final_carrier_signed + 17'sd32768;

    // =========================================================================
    // AM 调幅逻辑也同步更新
    // =========================================================================
    wire signed [33:0] am_mult = final_carrier_signed * mod_signed; 
    wire [15:0] am_unsigned_out = am_mult[30:15] + 16'd32768; 

    // 根据模式输出最终波形
    always @(*) begin
        case (mod_type)
            2'b00: signal_out = cw_fm_unsigned_out; // 【修改】CW 输出缩放后的波形
            2'b01: signal_out = am_unsigned_out;    // AM 输出
            2'b10: signal_out = cw_fm_unsigned_out; // 【修改】FM 输出缩放后的波形
            default: signal_out = cw_fm_unsigned_out;
        endcase
    end
endmodule

    /*wire signed [16:0] carrier_signed = $signed({1'b0, sin_u_c}) - 17'sd32768;

    // 3. AM 幅度乘法与波形选择
    wire signed [33:0] am_mult = carrier_signed * mod_signed; 
    wire [15:0] am_unsigned_out = am_mult[30:15] + 16'd32768; 

    always @(*) begin
        case (mod_type)
            2'b00: signal_out = sin_u_c;           
            2'b01: signal_out = am_unsigned_out;   
            2'b10: signal_out = sin_u_c;           
            default: signal_out = sin_u_c;
        endcase
    end
endmodule*/
