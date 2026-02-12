module PCM (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       enable,

    input  wire [7:0] in0,
    input  wire [7:0] in1,
    input  wire [7:0] in2,
    input  wire [7:0] in3,
    input  wire [7:0] in4,
    input  wire [7:0] in5,
    input  wire [7:0] in6,
    input  wire [7:0] in7,

    output reg  [7:0] pcm_out0,
    output reg  [7:0] pcm_out1
);   

    // --------------------------------------------------
    // FSM state encoding
    // --------------------------------------------------
    localparam [1:0] S_IDLE = 2'd0;
    localparam [1:0] S_LOAD = 2'd1;
    localparam [1:0] S_READ = 2'd2;

    reg [1:0] current_state_r, next_state_w;

    // --------------------------------------------------
    // Datapath
    // --------------------------------------------------
    reg [2:0] idx;                 // 0,2,4,6
    reg [7:0] RegBank [0:7];

    wire [2:0] idx_next = (idx == 3'd6) ? 3'd0 : (idx + 3'd2);

    // --------------------------------------------------
    // Control signals
    // --------------------------------------------------
    reg do_load_w;
    reg do_read_w;
    reg idx_clr_w;
    reg idx_inc_w;

    integer i;

    // --------------------------------------------------
    // 1) State register
    // --------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            current_state_r <= S_IDLE;
        else
            current_state_r <= next_state_w;
    end

    // --------------------------------------------------
    // 2) Next-state logic
    // --------------------------------------------------
    always @(*) begin
        next_state_w = current_state_r;

        case (current_state_r)
            S_IDLE: begin
                if (enable)
                    next_state_w = S_LOAD;
            end

            S_LOAD: begin
                if (enable)
                    next_state_w = S_READ;
                else
                    next_state_w = S_IDLE;
            end

            S_READ: begin
                next_state_w = S_READ; // stay
            end

            default:
                next_state_w = S_IDLE;
        endcase
    end

    // --------------------------------------------------
    // 3) FSM output / control logic
    // --------------------------------------------------
    always @(*) begin
        // defaults
        do_load_w = 1'b0;
        do_read_w = 1'b0;
        idx_clr_w = 1'b0;
        idx_inc_w = 1'b0;

        case (current_state_r)
            S_IDLE: begin
                if (enable)
                    idx_clr_w = 1'b1;
            end

            S_LOAD: begin
                if (enable) begin
                    do_load_w = 1'b1;
                    idx_clr_w = 1'b1;
                end
            end

            S_READ: begin
                if (enable) begin
                    do_read_w = 1'b1;
                    idx_inc_w = 1'b1;
                end
            end
        endcase
    end

    // --------------------------------------------------
    // Datapath registers
    // --------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            idx       <= 3'd0;
            pcm_out0 <= 8'd0;
            pcm_out1 <= 8'd0;
            for (i = 0; i < 8; i = i + 1)
                RegBank[i] <= 8'd0;
        end
        else begin
            // idx control
            if (idx_clr_w)
                idx <= 3'd0;
            else if (idx_inc_w)
                idx <= idx_next;
            else
                idx <= idx;

            // load snapshot
            if (do_load_w) begin
                RegBank[0] <= in0;
                RegBank[1] <= in1;
                RegBank[2] <= in2;
                RegBank[3] <= in3;
                RegBank[4] <= in4;
                RegBank[5] <= in5;
                RegBank[6] <= in6;
                RegBank[7] <= in7;
            end
            else begin
                for (i = 0; i < 8; i = i + 1)
                    RegBank[i] <= RegBank[i];
            end

            // read two values per clock
            if (do_read_w) begin
                pcm_out0 <= RegBank[idx];
                pcm_out1 <= RegBank[idx + 1'b1];
            end
            else begin
                pcm_out0 <= pcm_out0;
                pcm_out1 <= pcm_out1;
            end
        end
    end

endmodule
