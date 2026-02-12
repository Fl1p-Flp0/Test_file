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

    // ------------------------------------------------------------
    // Parameters / Decls
    // ------------------------------------------------------------
    localparam [1:0] S_IDLE = 2'd0;
    localparam [1:0] S_LOAD = 2'd1;
    localparam [1:0] S_READ = 2'd2;

    reg  [1:0] current_state_r, next_state_w;

    reg  [3:0] idx;
    reg  [55:0] RegBank [0:14];

    wire [3:0] idx_next = (idx == 4'd14) ? 4'd0 : (idx + 4'd1);

    // control signals (from "output/control" FSM block)
    reg do_load_w;
    reg do_read_w;
    reg idx_clr_w;
    reg idx_inc_w;

    integer i;

    // ------------------------------------------------------------
    // 1) State register: only updates current_state_r
    // ------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            current_state_r <= S_IDLE;
        end
        else begin
            current_state_r <= next_state_w;
        end
    end

    // ------------------------------------------------------------
    // 2) Next-state combinational logic
    // ------------------------------------------------------------
    always @(*) begin
        // Default: hold state
        next_state_w = current_state_r;

        case (current_state_r)
            S_IDLE: begin
                if (enable) next_state_w = S_LOAD;
                else        next_state_w = S_IDLE;
            end

            S_LOAD: begin
                // LOAD consumes 1 cycle; require enable high to proceed
                if (enable) next_state_w = S_READ;
                else        next_state_w = S_IDLE;
            end

            S_READ: begin
                // Stay in READ; enable only gates stepping
                next_state_w = S_READ;
            end

            default: begin
                next_state_w = S_IDLE;
            end
        endcase
    end

    // ------------------------------------------------------------
    // 3) Output / control combinational logic (defaults + overrides)
    // ------------------------------------------------------------
    always @(*) begin
        // Default control values (professional style)
        do_load_w = 1'b0;
        do_read_w = 1'b0;
        idx_clr_w = 1'b0;
        idx_inc_w = 1'b0;

        case (current_state_r)
            S_IDLE: begin
                if (enable) begin
                    // next cycle will be LOAD; we can also clear idx now
                    idx_clr_w = 1'b1;
                end
            end

            S_LOAD: begin
                if (enable) begin
                    do_load_w = 1'b1;  // snapshot inputs into RegBank
                    idx_clr_w = 1'b1;  // start reading from 0 in READ
                end
            end

            S_READ: begin
                if (enable) begin
                    do_read_w = 1'b1;  // output RegBank[idx]
                    idx_inc_w = 1'b1;  // advance pointer
                end
            end
        endcase
    end

    // ------------------------------------------------------------
    // Datapath registers: RegBank, idx, info_out
    // ------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            idx      <= 4'd0;
            info_out <= 56'd0;
            for (i = 0; i < 15; i = i + 1) begin
                RegBank[i] <= 56'd0;
            end
        end
        else begin
            // idx update (full cases)
            if (idx_clr_w) begin
                idx <= 4'd0;
            end
            else if (idx_inc_w) begin
                idx <= idx_next;
            end
            else begin
                idx <= idx;
            end

            // load RegBank (full cases)
            if (do_load_w) begin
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
            end
            else begin
                for (i = 0; i < 15; i = i + 1) begin
                    RegBank[i] <= RegBank[i];
                end
            end

            // info_out update (full cases)
            if (do_read_w) begin
                info_out <= RegBank[idx];
            end
            else begin
                info_out <= info_out;
            end
        end
    end

endmodule
