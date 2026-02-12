module pcm_register (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        enable,

    output reg signed [6:0] pcm_out0,
    output reg signed [6:0] pcm_out1,
    output reg signed [6:0] pcm_out2,
    output reg signed [6:0] pcm_out3,
    output reg signed [6:0] pcm_out4
);

    reg [4:0] col_idx; // 0..19
    reg signed [6:0] PCM [0:4][0:19];

    initial begin
        PCM[0] = '{ 5,14,12, 1, 2,37,45,26,24, 0, 3,-1,34, 7,46,10,-1,-1,-1,-1};
        PCM[1] = '{ 0,35, 1,26, 0,10,16,16,34, 4, 2,23, 0,51,-1,49,20,-1,-1,-1};
        PCM[2] = '{12,28,22,46, 3,16,51, 2,25,29,19,18,52,-1,37,-1,34,39,-1,-1};
        PCM[3] = '{ 0,51,16,31,13,39,27,33, 8,27,53,13,-1,52,33,-1,-1,38, 7,-1};
        PCM[4] = '{36, 6, 3,51, 4,19, 4,45,48, 9,-1,11,22,23,43,-1,-1,-1,14, 1};
    end

    // next column (không cần if lồng)
    wire [4:0] col_next = (col_idx == 5'd19) ? 5'd0 : (col_idx + 5'd1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            col_idx  <= 5'd0;

            pcm_out0 <= 7'sd0;
            pcm_out1 <= 7'sd0;
            pcm_out2 <= 7'sd0;
            pcm_out3 <= 7'sd0;
            pcm_out4 <= 7'sd0;
        end
        else begin
            if (enable) begin
                // xuất 5 giá trị của cột hiện tại
                pcm_out0 <= PCM[0][col_idx];
                pcm_out1 <= PCM[1][col_idx];
                pcm_out2 <= PCM[2][col_idx];
                pcm_out3 <= PCM[3][col_idx];
                pcm_out4 <= PCM[4][col_idx];

                // cập nhật cột bằng col_next (không if lồng)
                col_idx  <= col_next;
            end
            else begin
                // enable=0: giữ nguyên (đủ case, không bỏ sót)
                col_idx  <= col_idx;

                pcm_out0 <= pcm_out0;
                pcm_out1 <= pcm_out1;
                pcm_out2 <= pcm_out2;
                pcm_out3 <= pcm_out3;
                pcm_out4 <= pcm_out4;
            end
        end
    end

endmodule
