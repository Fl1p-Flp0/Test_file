module Info (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        enable,

    input  wire [55:0] in0,
    input  wire [55:0] in1,
    input  wire [55:0] in2,
    input  wire [55:0] in3,
    input  wire [55:0] in4,
    input  wire [55:0] in5,
    input  wire [55:0] in6,
    input  wire [55:0] in7,
    input  wire [55:0] in8,
    input  wire [55:0] in9,
    input  wire [55:0] in10,
    input  wire [55:0] in11,
    input  wire [55:0] in12,
    input  wire [55:0] in13,
    input  wire [55:0] in14,

    output reg  [55:0] info_out
);

    // FSM state encoding
    localparam [1:0] S_IDLE = 2'd0;
    localparam [1:0] S_LOAD = 2'd1;
    localparam [1:0] S_READ = 2'd2;

    reg [1:0]  state;
    reg [3:0]  idx;                 // 0..14
    reg [55:0] RegBank [0:14];

    wire [3:0] idx_next = (idx == 4'd14) ? 4'd0 : (idx + 4'd1);

    integer i;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state    <= S_IDLE;
            idx      <= 4'd0;
            info_out <= 56'd0;
            for (i = 0; i < 15; i = i + 1) begin
                RegBank[i] <= 56'd0;
            end
        end
        else begin
            case (state)

                // -------------------------
                // IDLE: chờ enable để bắt đầu frame mới
                // -------------------------
                S_IDLE: begin
                    if (enable) begin
                        // chuyển sang LOAD (nạp ở chu kỳ này)
                        state <= S_LOAD;

                        // giữ nguyên idx hoặc set về 0 đều được; mình set về 0 cho rõ
                        idx <= 4'd0;

                        // output trong IDLE khi bắt đầu: chọn 0 (hoặc giữ nguyên tùy spec)
                        info_out <= 56'd0;

                        // RegBank giữ nguyên ở IDLE->LOAD? (chu kỳ LOAD sẽ nạp)
                        for (i = 0; i < 15; i = i + 1) begin
                            RegBank[i] <= RegBank[i];
                        end
                    end
                    else begin
                        // đầy đủ trường hợp: giữ nguyên tất cả
                        state    <= state;
                        idx      <= idx;
                        info_out <= info_out;
                        for (i = 0; i < 15; i = i + 1) begin
                            RegBank[i] <= RegBank[i];
                        end
                    end
                end

                // -------------------------
                // LOAD: nạp snapshot input vào RegBank (1 chu kỳ)
                // -------------------------
                S_LOAD: begin
                    if (enable) begin
                        // nạp
                        RegBank[0]  <= in0;
                        RegBank[1]  <= in1;
                        RegBank[2]  <= in2;
                        RegBank[3]  <= in3;
                        RegBank[4]  <= in4;
                        RegBank[5]  <= in5;
                        RegBank[6]  <= in6;
                        RegBank[7]  <= in7;
                        RegBank[8]  <= in8;
                        RegBank[9]  <= in9;
                        RegBank[10] <= in10;
                        RegBank[11] <= in11;
                        RegBank[12] <= in12;
                        RegBank[13] <= in13;
                        RegBank[14] <= in14;

                        // sang READ ở chu kỳ kế tiếp
                        state <= S_READ;

                        // bắt đầu đọc từ 0
                        idx <= 4'd0;

                        // chu kỳ LOAD: chưa đọc được giá trị mới từ RegBank (non-blocking)
                        info_out <= 56'd0;
                    end
                    else begin
                        // nếu enable rơi xuống 0 giữa chừng: quay về IDLE (hoặc giữ LOAD tùy bạn)
                        // mình chọn quay về IDLE để "chờ enable lại" cho sạch hành vi
                        state <= S_IDLE;

                        idx      <= idx;
                        info_out <= info_out;
                        for (i = 0; i < 15; i = i + 1) begin
                            RegBank[i] <= RegBank[i];
                        end
                    end
                end

                // -------------------------
                // READ: enable=1 thì xuất tuần tự, enable=0 thì hold
                // -------------------------
                S_READ: begin
                    if (enable) begin
                        info_out <= RegBank[idx];
                        idx      <= idx_next;

                        // giữ state ở READ
                        state <= state;

                        // RegBank giữ nguyên trong READ
                        for (i = 0; i < 15; i = i + 1) begin
                            RegBank[i] <= RegBank[i];
                        end
                    end
                    else begin
                        // hold khi enable=0
                        state    <= state;
                        idx      <= idx;
                        info_out <= info_out;
                        for (i = 0; i < 15; i = i + 1) begin
                            RegBank[i] <= RegBank[i];
                        end
                    end
                end

                // -------------------------
                // default: an toàn
                // -------------------------
                default: begin
                    state    <= S_IDLE;
                    idx      <= 4'd0;
                    info_out <= 56'd0;
                    for (i = 0; i < 15; i = i + 1) begin
                        RegBank[i] <= 56'd0;
                    end
                end

            endcase
        end
    end

endmodule
