`timescale 1 ns / 1 ps

	module I2C_v1_0 #
	(
		// Users to add parameters here

		// User parameters ends
		// Do not modify the parameters beyond this line


		// Parameters of Axi Slave Bus Interface S00_AXI
		parameter integer C_S00_AXI_DATA_WIDTH	= 32,
		parameter integer C_S00_AXI_ADDR_WIDTH	= 4
	)
	(
		// Users to add ports here
		output scl,
		inout sda,

		// User ports ends
		// Do not modify the ports beyond this line


		// Ports of Axi Slave Bus Interface S00_AXI
		input wire  s00_axi_aclk,
		input wire  s00_axi_aresetn,
		input wire [C_S00_AXI_ADDR_WIDTH-1 : 0] s00_axi_awaddr,
		input wire [2 : 0] s00_axi_awprot,
		input wire  s00_axi_awvalid,
		output wire  s00_axi_awready,
		input wire [C_S00_AXI_DATA_WIDTH-1 : 0] s00_axi_wdata,
		input wire [(C_S00_AXI_DATA_WIDTH/8)-1 : 0] s00_axi_wstrb,
		input wire  s00_axi_wvalid,
		output wire  s00_axi_wready,
		output wire [1 : 0] s00_axi_bresp,
		output wire  s00_axi_bvalid,
		input wire  s00_axi_bready,
		input wire [C_S00_AXI_ADDR_WIDTH-1 : 0] s00_axi_araddr,
		input wire [2 : 0] s00_axi_arprot,
		input wire  s00_axi_arvalid,
		output wire  s00_axi_arready,
		output wire [C_S00_AXI_DATA_WIDTH-1 : 0] s00_axi_rdata,
		output wire [1 : 0] s00_axi_rresp,
		output wire  s00_axi_rvalid,
		input wire  s00_axi_rready
	);
// Instantiation of Axi Bus Interface S00_AXI
	I2C_v1_0_S00_AXI # ( 
		.C_S_AXI_DATA_WIDTH(C_S00_AXI_DATA_WIDTH),
		.C_S_AXI_ADDR_WIDTH(C_S00_AXI_ADDR_WIDTH)
	) I2C_v1_0_S00_AXI_inst (
		.S_AXI_ACLK(s00_axi_aclk),
		.S_AXI_ARESETN(s00_axi_aresetn),
		.S_AXI_AWADDR(s00_axi_awaddr),
		.S_AXI_AWPROT(s00_axi_awprot),
		.S_AXI_AWVALID(s00_axi_awvalid),
		.S_AXI_AWREADY(s00_axi_awready),
		.S_AXI_WDATA(s00_axi_wdata),
		.S_AXI_WSTRB(s00_axi_wstrb),
		.S_AXI_WVALID(s00_axi_wvalid),
		.S_AXI_WREADY(s00_axi_wready),
		.S_AXI_BRESP(s00_axi_bresp),
		.S_AXI_BVALID(s00_axi_bvalid),
		.S_AXI_BREADY(s00_axi_bready),
		.S_AXI_ARADDR(s00_axi_araddr),
		.S_AXI_ARPROT(s00_axi_arprot),
		.S_AXI_ARVALID(s00_axi_arvalid),
		.S_AXI_ARREADY(s00_axi_arready),
		.S_AXI_RDATA(s00_axi_rdata),
		.S_AXI_RRESP(s00_axi_rresp),
		.S_AXI_RVALID(s00_axi_rvalid),
		.S_AXI_RREADY(s00_axi_rready),
    	.cmd_start(cmd_start),
    	.cmd_write(cmd_write),
    	.cmd_read(cmd_read),
    	.cmd_stop(cmd_stop),
    	.tx_data(tx_data),
    	.rx_data(rx_data),
    	.ack_in(ack_in),
    	.ack_out(ack_out),
    	.busy(busy),
    	.done(done)
	);

    	wire cmd_start;
    	wire cmd_write;
    	wire cmd_read;
    	wire cmd_stop;
    	wire [7:0] tx_data;
    	wire [7:0] rx_data;
    	wire ack_in;
    	wire ack_out;
    	wire busy;
    	wire done;

	// Add user logic here
	i2c_master_v U_I2C_MASTER(
    	.clk(s00_axi_aclk),
    	.reset(~s00_axi_aresetn),
    	.cmd_start(cmd_start),
    	.cmd_write(cmd_write),
    	.cmd_read(cmd_read),
    	.cmd_stop(cmd_stop),
    	.tx_data(tx_data),
    	.rx_data(rx_data),
    	.ack_in(ack_in),
    	.ack_out(ack_out),
    	.busy(busy),
    	.done(done),
    	.sda(sda),
    	.scl(scl)
	);	

	// User logic ends

	endmodule



module i2c_master_v (
    input clk,
    input reset,

    input cmd_start,
    input cmd_write,
    input cmd_read,
    input cmd_stop,

    input [7:0] tx_data,
    output reg [7:0] rx_data,
    input ack_in,
    output reg ack_out,
   
    output busy,
    output reg done,

    inout  sda,
    output scl
);
    wire sda_o;
    wire sda_i;

    assign sda_o = sda_r;
    assign sda = sda_o ? 1'bz : 1'b0;
    assign sda_i = sda;            /* ★ SDA 핀을 입력으로 읽기 (ACK/read 판정에 필수) */

	parameter IDLE     = 3'd0,
      	    START    = 3'd1,
      	 	WAIT_CMD = 3'd2,
      	    DATA     = 3'd3,
      	    DATA_ACK = 3'd4,
      	    STOP     = 3'd5;

	reg [2:0] state;

    reg       qtr_tick;
    reg scl_r, sda_r;
    reg [7:0] div_cnt;
    reg [2:0] bit_cnt;
    reg [1:0] step;
    reg [7:0] tx_shift_reg;
    reg [7:0] rx_shift_reg;
    reg       is_read;
    reg       ack_in_r;

    assign scl   = scl_r;
    assign busy  = (state != IDLE);

	reg cmd_start_d;
	reg cmd_write_d;
	reg cmd_read_d;
	reg cmd_stop_d;
	wire cmd_start_pulse;
	wire cmd_write_pulse;
	wire cmd_read_pulse;
	wire cmd_stop_pulse;

	assign cmd_start_pulse = cmd_start & ~cmd_start_d;
	assign cmd_write_pulse = cmd_write & ~cmd_write_d;
	assign cmd_read_pulse = cmd_read & ~cmd_read_d;
	assign cmd_stop_pulse = cmd_stop & ~cmd_stop_d;

	// done sticky 클리어용: 임의 cmd 비트의 rising edge 감지
	wire cmd_any = cmd_start | cmd_write | cmd_read | cmd_stop;
	reg  cmd_any_d;
	wire cmd_any_pulse = cmd_any & ~cmd_any_d;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            div_cnt  <= 0;
            qtr_tick <= 1'b0;
			cmd_start_d <= 1'b0;
			cmd_write_d <= 1'b0;
			cmd_read_d  <= 1'b0;
			cmd_stop_d  <= 1'b0;
			cmd_any_d   <= 1'b0;
        end else begin
			cmd_start_d <= cmd_start;
			cmd_write_d <= cmd_write;
			cmd_read_d  <= cmd_read;
			cmd_stop_d  <= cmd_stop;
			cmd_any_d   <= cmd_any;
            if (div_cnt == 250 - 1) begin
                div_cnt  <= 0;
                qtr_tick <= 1'b1;
            end else begin
                div_cnt  <= div_cnt + 1;
                qtr_tick <= 1'b0;
            end
        end
    end

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state        <= IDLE;
            scl_r        <= 1'b1;
            sda_r        <= 1'b1;
            step         <= 0;
            done         <= 1'b0;
            tx_shift_reg <= 0;
            rx_shift_reg <= 0;
            is_read      <= 1'b0;
            bit_cnt      <= 0;
            ack_in_r     <= 1'b1;
        end else begin
            if (cmd_any_pulse) done <= 1'b0;  // 새 명령 시작 시 done 클리어
            case (state)
                IDLE: begin
                    scl_r <= 1'b1;
                    sda_r <= 1'b1;
                    if (cmd_start_pulse) begin
                        state <= START;
                        step  <= 0;
                    end
                end
                START: begin
                    if (qtr_tick) begin
                        case (step)
                            2'd0: begin
                                sda_r <= 1'b1;
                                scl_r <= 1'b1;
                                step  <= 2'd1;
                            end
                            2'd1: begin
                                sda_r <= 1'b0;
                                scl_r <= 1'b1;
                                step  <= 2'd2;
                            end
                            2'd2: begin
                                sda_r <= 1'b0;
                                scl_r <= 1'b0;
                                step  <= 2'd3;
                            end
                            2'd3: begin
                                sda_r <= 1'b0;
                                scl_r <= 1'b0;
                                step  <= 2'd0;
                                done  <= 1'b1;
                                state <= WAIT_CMD;
                            end
                        endcase
                    end
                end
                WAIT_CMD: begin
                    if (cmd_write_pulse) begin
                        tx_shift_reg <= tx_data;
                        bit_cnt      <= 0;
                        is_read      <= 1'b0;
                        state        <= DATA;
                    end else if (cmd_read_pulse) begin
                        rx_shift_reg <= 0;
                        bit_cnt      <= 0;
                        is_read      <= 1'b1;
                        ack_in_r     <= ack_in;
                        state        <= DATA;
                    end else if (cmd_stop_pulse) begin
                        state <= STOP;
                    end else if (cmd_start_pulse) begin
                        state <= START;
                    end
                end
                DATA: begin
                    if (qtr_tick) begin
                        case (step)
                            2'd0: begin
                                step  <= 2'd1;
                                scl_r <= 1'b0;
                                sda_r <= is_read ? 1'b1 : tx_shift_reg[7];
                            end
                            2'd1: begin
                                step  <= 2'd2;
                                scl_r <= 1'b1;
                            end
                            2'd2: begin
                                step  <= 2'd3;
                                scl_r <= 1'b1;
                            end
                            2'd3: begin
                                step  <= 2'd0;
                                scl_r <= 1'b0;
                                if (is_read)
                                    rx_shift_reg <= {rx_shift_reg[6:0], sda_i};
                                else
                                    tx_shift_reg <= {tx_shift_reg[6:0], 1'b0};
                                if (bit_cnt == 7) state <= DATA_ACK;
                                else bit_cnt <= bit_cnt + 1;
                            end
                        endcase
                    end
                end
                DATA_ACK: begin
                    if (qtr_tick) begin
                        case (step)
                            2'd0: begin
                                step  <= 2'd1;
                                scl_r <= 1'b0;
                                sda_r <= is_read ? ack_in_r : 1'b1;
                            end
                            2'd1: begin
                                step  <= 2'd2;
                                scl_r <= 1'b1;
                            end
                            2'd2: begin
                                step  <= 2'd3;
                                scl_r <= 1'b1;
                                if (!is_read) ack_out <= sda_i;
                                else rx_data <= rx_shift_reg;
                            end
                            2'd3: begin
                                step  <= 2'd0;
                                scl_r <= 1'b0;
                                state <= WAIT_CMD;
                                done  <= 1'b1;
                            end
                        endcase
                    end
                end
                STOP: begin
                    if (qtr_tick) begin
                        case (step)
                            2'd0: begin
                                sda_r <= 1'b0;
                                scl_r <= 1'b0;
                                step  <= 2'd1;
                            end
                            2'd1: begin
                                sda_r <= 1'b0;
                                scl_r <= 1'b1;
                                step  <= 2'd2;
                            end
                            2'd2: begin
                                sda_r <= 1'b1;
                                scl_r <= 1'b1;
                                step  <= 2'd3;
                            end
                            2'd3: begin
                                sda_r <= 1'b1;
                                scl_r <= 1'b1;
                                step  <= 2'd0;
                                done <= 1'b1;
                                state <= IDLE;
                            end
                        endcase
                    end
                end
            endcase
        end
    end

endmodule
