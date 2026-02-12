`timescale 1ns/1ps

module tb_Info;

  // ----------------------------
  // DUT I/O
  // ----------------------------
  reg         clk;
  reg         rst_n;
  reg         enable;

  reg  [55:0] in0, in1, in2, in3, in4, in5, in6, in7, in8, in9, in10, in11, in12, in13, in14;
  wire [55:0] info_out;

  // ----------------------------
  // Instantiate DUT
  // ----------------------------
  Info dut (
    .clk(clk),
    .rst_n(rst_n),
    .enable(enable),
    .in0(in0),   .in1(in1),   .in2(in2),   .in3(in3),   .in4(in4),
    .in5(in5),   .in6(in6),   .in7(in7),   .in8(in8),   .in9(in9),
    .in10(in10), .in11(in11), .in12(in12), .in13(in13), .in14(in14),
    .info_out(info_out)
  );

  // ----------------------------
  // Clock gen: 100MHz (10ns period)
  // ----------------------------
  initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
  end

  // ----------------------------
  // Helpers
  // ----------------------------
  task apply_inputs;
    input [55:0] base;
    begin
      in0  = base + 56'd0;
      in1  = base + 56'd1;
      in2  = base + 56'd2;
      in3  = base + 56'd3;
      in4  = base + 56'd4;
      in5  = base + 56'd5;
      in6  = base + 56'd6;
      in7  = base + 56'd7;
      in8  = base + 56'd8;
      in9  = base + 56'd9;
      in10 = base + 56'd10;
      in11 = base + 56'd11;
      in12 = base + 56'd12;
      in13 = base + 56'd13;
      in14 = base + 56'd14;
    end
  endtask

  task expect;
    input [55:0] exp;
    input [1023:0] msg;
    begin
      // sample after posedge to match nonblocking update visibility
      #1;
      if (info_out !== exp) begin
        $display("[%0t] ERROR: %s | exp=%h got=%h", $time, msg, exp, info_out);
        $fatal(1);
      end else begin
        $display("[%0t] PASS : %s | out=%h", $time, msg, info_out);
      end
    end
  endtask

  // one enable pulse aligned to clock
  task step_enable;
    begin
      enable = 1'b1;
      @(posedge clk);
      enable = 1'b0;
    end
  endtask

  // keep enable high for n cycles
  task run_enable_cycles;
    input integer n;
    integer k;
    begin
      enable = 1'b1;
      for (k = 0; k < n; k = k + 1) begin
        @(posedge clk);
      end
      enable = 1'b0;
    end
  endtask

  // ----------------------------
  // Main stimulus
  // ----------------------------
  integer j;
  reg [55:0] base;

  initial begin
    // init
    enable = 1'b0;
    apply_inputs(56'h1000); // arbitrary init

    rst_n = 1'b0;
    repeat (2) @(posedge clk);
    rst_n = 1'b1;
    @(posedge clk);

    // After reset, output should be 0
    expect(56'd0, "After reset release, info_out stays 0 (no enable)");

    // ------------------------------------------------------------
    // TEST 1: Keep enable high across IDLE->LOAD->READ and check sequence
    // Behavior from your FSM:
    //   cycle entering IDLE with enable=1 => goes S_LOAD, info_out=0
    //   next cycle in S_LOAD with enable=1 => loads, goes S_READ, info_out=0
    //   next cycles in S_READ with enable=1 => out RegBank[0],1,2,...
    // ------------------------------------------------------------
    base = 56'h2000;
    apply_inputs(base);

    // drive enable high for 2 (IDLE->LOAD and LOAD) + 15 read cycles
    enable = 1'b1;

    // IDLE cycle (transition to S_LOAD): out forced to 0
    @(posedge clk);
    expect(56'd0, "IDLE->S_LOAD (enable=1): info_out=0");

    // LOAD cycle (loads, transition to S_READ): out forced to 0
    @(posedge clk);
    expect(56'd0, "S_LOAD (enable=1): loading snapshot, info_out=0");

    // Now in READ: expect base+0..base+14 each cycle
    for (j = 0; j < 15; j = j + 1) begin
      @(posedge clk);
      expect(base + j[55:0], "S_READ (enable=1): sequential output");
    end

    // Wrap: next should be base+0 again
    @(posedge clk);
    expect(base + 56'd0, "S_READ wrap-around to RegBank[0]");

    enable = 1'b0;
    @(posedge clk);

    // ------------------------------------------------------------
    // TEST 2: Hold in READ when enable=0 (output holds)
    // ------------------------------------------------------------
    // At this point we are in S_READ and last output was base+0.
    // Advance one read to make output known, then disable and check it holds.
    enable = 1'b1;
    @(posedge clk);
    expect(base + 56'd1, "Advance one step in READ to RegBank[1]");
    enable = 1'b0;

    // Hold several cycles: output should remain base+1
    repeat (3) begin
      @(posedge clk);
      expect(base + 56'd1, "Hold in READ with enable=0: info_out stable");
    end

    // ------------------------------------------------------------
    // TEST 3: Show that changing inputs after load does NOT affect outputs
    // (because RegBank holds snapshot)
    // ------------------------------------------------------------
    // Re-enable a couple cycles and verify still reading old snapshot
    enable = 1'b1;
    @(posedge clk);
    expect(base + 56'd2, "READ continues old snapshot (before changing inputs)");

    // Change inputs drastically while still in READ
    apply_inputs(56'hA000);

    @(posedge clk);
    expect(base + 56'd3, "READ still outputs old snapshot even after inputs change");

    enable = 1'b0;

    // ------------------------------------------------------------
    // TEST 4: Drop enable during LOAD -> goes back to IDLE
    // ------------------------------------------------------------
    // Reset to get back deterministic path
    rst_n = 1'b0;
    repeat (2) @(posedge clk);
    rst_n = 1'b1;
    @(posedge clk);

    apply_inputs(56'h3000);

    // pulse enable only 1 cycle: IDLE->S_LOAD, then disable so S_LOAD sees enable=0 => back to IDLE
    enable = 1'b1;
    @(posedge clk);
    expect(56'd0, "IDLE->S_LOAD one-cycle enable: info_out=0");
    enable = 1'b0;

    // Next cycle: in S_LOAD with enable=0 => back to IDLE, output holds previous
    @(posedge clk);
    expect(56'd0, "S_LOAD with enable=0 -> back to IDLE, info_out holds 0");

    // Now do a full proper load+read again to confirm works after aborted load
    apply_inputs(56'h4000);
    enable = 1'b1;

    @(posedge clk); expect(56'd0, "IDLE->S_LOAD (second attempt): info_out=0");
    @(posedge clk); expect(56'd0, "S_LOAD (second attempt): info_out=0");
    @(posedge clk); expect(56'h4000, "S_READ starts: RegBank[0]");

    enable = 1'b0;

    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
