module Info (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       enable,

    input  wire [7:0] in0,
    input  wire [7:0] in1,

    output reg  [7:0] info_out
);

    // --------------------------------------------------
    // FSM state encoding
    // --------------------------------------------------
    localparam [1:0] S_IDLE = 2'd0;
    localparam [1:0] S_LOAD = 2'd1;
    localparam [1:0] S_READ = 2'd2;

    reg [1:0] current_state_r, next_state_w;

    // --------------------------------------------------
    // Datapath registers
    // --------------------------------------------------
    reg        idx;              // 0 or 1
    reg [7:0]  RegBank [0:1];

    wire idx_next = ~idx;        // toggle 0 <-> 1

    // --------------------------------------------------
    // Control signals (from FSM output logic)
    // --------------------------------------------------
    reg do_load_w;
    reg do_read_w;
    reg idx_clr_w;
    reg idx_toggle_w;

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
        do_load_w     = 1'b0;
        do_read_w     = 1'b0;
        idx_clr_w     = 1'b0;
        idx_toggle_w  = 1'b0;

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
                    do_read_w    = 1'b1;
                    idx_toggle_w = 1'b1;
                end
            end
        endcase
    end

    // --------------------------------------------------
    // Datapath registers
    // --------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            idx      <= 1'b0;
            info_out <= 8'd0;
            RegBank[0] <= 8'd0;
            RegBank[1] <= 8'd0;
        end
        else begin
            // idx control
            if (idx_clr_w)
                idx <= 1'b0;
            else if (idx_toggle_w)
                idx <= idx_next;
            else
                idx <= idx;

            // load snapshot
            if (do_load_w) begin
                RegBank[0] <= in0;
                RegBank[1] <= in1;
            end
            else begin
                RegBank[0] <= RegBank[0];
                RegBank[1] <= RegBank[1];
            end

            // read
            if (do_read_w)
                info_out <= RegBank[idx];
            else
                info_out <= info_out;
        end
    end

endmodule
