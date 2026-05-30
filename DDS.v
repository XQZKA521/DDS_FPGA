module DDS(
    input  wire clk_50M,      // 物理引脚接入 50MHz 时钟
    input  wire rst_n,        // 物理引脚接入复位按键
    input  wire RX,           // 物理引脚接入 MCU 的 TX
    output wire        dac904_clk,
    output wire [13:0] dac904_data // 【修改点1】：改为 14 位输出，接 DAC904
);

    wire [23:0] rx_frame;
    wire        rx_irq;

    // 实例化帧解析模块
    UartFrameRX UartFrameRX_inst(
        .clk_50M    (clk_50M),
        .rst_n      (rst_n),
        .RX         (RX),
        .data_frame (rx_frame),
        .irq        (rx_irq)
    );
	 // 解析地址与数据
    wire [7:0]  ctrl_addr  = rx_frame[7:0];   
    wire [15:0] ctrl_value = rx_frame[23:8];  

    reg [31:0] dds_fre_c;
    reg [1:0]  dds_mod_type; 
    reg [15:0] dds_amp; // 【新增】用来存储波幅的寄存器

    // 寄存器控制逻辑
    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) begin
            dds_fre_c    <= 32'd2000;
            dds_mod_type <= 2'b00;    
            dds_amp      <= 16'd32768; // 【新增】复位时默认满幅度 (1.0倍)
        end 
        else if (rx_irq) begin
            case (ctrl_addr)
                8'h01: dds_fre_c[15:0]  <= ctrl_value;      // 低16位频率
                8'h02: dds_fre_c[31:16] <= ctrl_value;      // 高16位频率
                8'h03: dds_mod_type     <= ctrl_value[1:0]; // 模式
                8'h04: dds_amp          <= ctrl_value;      // 【新增】分配地址 0x04 控制波幅
                default: ;
            endcase
        end
    end

    wire [15:0] internal_signal;
    
    // 实例化 DDS 引擎 (连接刚建好的波幅寄存器)
    DDS_Modulation DDS_Modulation_inst(
        .clk_50M      (clk_50M),
        .rst_n        (rst_n),
        .fre_c        (dds_fre_c),
        .fre_m        (32'd2000),     
        .mod_type     (dds_mod_type),
        .fm_dev_coeff (16'd100),   
        .am_depth     (dds_amp),      // 【修改】将写死的 16'd100 改为 dds_amp 寄存器
        .signal_out   (internal_signal) 
    );

    // 解析地址与数据
   /* wire [7:0]  ctrl_addr  = rx_frame[7:0];   
    wire [15:0] ctrl_value = rx_frame[23:8];  

    reg [31:0] dds_fre_c;    
    reg [1:0]  dds_mod_type; 

    // 寄存器控制逻辑
    always @(posedge clk_50M or negedge rst_n) begin
        if (!rst_n) begin
            dds_fre_c    <= 32'd1000; 
            dds_mod_type <= 2'b00;    
        end 
        else if (rx_irq) begin
            case (ctrl_addr)
                8'h01: dds_fre_c[15:0]  <= ctrl_value;      
                8'h02: dds_fre_c[31:16] <= ctrl_value;      
                8'h03: dds_mod_type     <= ctrl_value[1:0]; 
                default: ;
            endcase
        end
    end

    // 【修改点2】：新增一个内部 wire，用来接收 16 位的完整引擎输出
    wire [15:0] internal_signal;

    // 实例化 DDS 引擎
    DDS_Modulation DDS_Modulation_inst(
        .clk_50M      (clk_50M),
        .rst_n        (rst_n),
        .fre_c        (dds_fre_c),
        .fre_m        (32'd1000),     
        .mod_type     (dds_mod_type),
        .fm_dev_coeff (16'd100),      
        .am_depth     (16'd100),      
        .signal_out   (internal_signal) // 输出给内部信号
    );*/

    // 【修改点3】：丢弃最低 2 位，截取高 14 位给 DAC904
    // 为什么要取高位？因为高位决定了波形的主要幅度，低位只是微小的精度修饰，丢弃低位对波形影响最小。
    assign dac904_data = internal_signal[15:2];
	assign dac904_clk = clk_50M;
endmodule
