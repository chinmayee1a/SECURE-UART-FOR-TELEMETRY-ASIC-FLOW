`timescale 1ns/1ps
// Port-only bench. Use identical sources for default-parameter RTL and flat gates.
// Source keeps the second request stable under backpressure until it is accepted.
module tb_boundary;
    reg clk=0, reset=1, sample_valid=0;
    reg [31:0] sequence_number=0, timestamp_ms=0, sensor_id=0;
    reg signed [15:0] temperature_centi_c=0;
    reg [15:0] sensor_status=0;
    reg [127:0] key=0;
    reg [95:0] message_iv=0;
    wire sample_ready, packet_done, uart_tx_line;
    secure_uart_telemetry_tx dut (.*);
    always #5 clk = ~clk;

    // Use the nominal baud interval, independently of the DUT's integer divider.
    localparam realtime BIT_NS = 1.0e9/115200.0;
    localparam [631:0] FRAME_1 = 632'ha500000000000000000000006701010000000000020000000000000000af31a82603810fc8d4fa6d3f32b7a8002aa138715dbefd84a65d4017930a423d1b730833180f6fcd8e06dc559c36e43cb6de;
    localparam [631:0] FRAME_2 = 632'ha5000000000000000000000068010100000000000f00000000000000008d491e539402a0723591aa25183ba85ab64ba8b8811abc0d3d97ab74197920c47f29ff3a2baec601855411d5b6d991fec1af;
    integer accepted=0, completed=0, decoded=0, stalled=0;
    reg prev_done=0, outstanding=0;
    time accepted_at;

    always @(posedge clk) begin
        if (reset) begin
            outstanding = 0;
            prev_done = 0;
        end else begin
            if ((^({sample_ready,packet_done,uart_tx_line})) === 1'bx)
                $fatal(1,"Unknown value on a public output");
            if (packet_done) begin
                if (!outstanding || !sample_ready || !uart_tx_line || prev_done)
                    $fatal(1,"Unexpected completion or pulse width");
                if (decoded != completed+1) $fatal(1,"Completion before the last byte");
                if ($time-accepted_at >= 100000000) $fatal(1,"Missed reporting budget");
                completed = completed+1;
                outstanding = 0;
            end
            if (outstanding && sample_ready) $fatal(1,"Ready before completion");
            if (sample_valid && !sample_ready) stalled = stalled+1;
            if (sample_valid && sample_ready) begin
                if (outstanding) $fatal(1,"Overlapping samples");
                accepted_at = $time;
                outstanding = 1;
                accepted = accepted+1;
            end
            prev_done = packet_done;
        end
    end

    task automatic offer(input integer id);
        begin
            sequence_number = id;
            timestamp_ms = 1000+id*100;
            temperature_centi_c = (id == 104) ? 16'sd12500 : -16'sd4000;
            sensor_id = (id == 104) ? 15 : 2;
            sensor_status = (id == 104) ? 3 : 1;
            key = (id == 104) ? 128'hffeeddccbbaa99887766554433221100 :
                                  128'h000102030405060708090a0b0c0d0e0f;
            message_iv = {64'd0,sequence_number};
            sample_valid = 1;
            do @(posedge clk); while (sample_ready !== 1'b1);
            @(negedge clk);
            sample_valid = 0;
            sequence_number=0; key=0; message_iv=0; sensor_id=0;
            timestamp_ms=0; sensor_status=0; temperature_centi_c=0;
        end
    endtask

    task automatic abort_and_recover;
        begin
            reset = 1;
            repeat(3) begin
                @(negedge clk);
                if ({sample_ready,packet_done,uart_tx_line} !== 3'b001)
                    $fatal(1,"Bad reset state");
            end
            reset = 0;
            repeat(4) begin
                @(negedge clk);
                if ({sample_ready,packet_done,uart_tx_line} !== 3'b101)
                    $fatal(1,"Bad reset recovery or phantom packet");
            end
        end
    endtask

    task automatic receive(input [631:0] expected);
        integer i,b;
        reg [7:0] actual;
        begin
            for (i=0; i<79; i=i+1) begin
                @(negedge uart_tx_line);
                #(BIT_NS/2.0);
                if (uart_tx_line !== 0) $fatal(1,"Invalid start");
                for (b=0; b<8; b=b+1) begin
                    #(BIT_NS);
                    actual[b] = uart_tx_line;
                end
                #(BIT_NS);
                if (uart_tx_line !== 1) $fatal(1,"Bad stop bit");
                if (actual !== expected[631-i*8 -: 8])
                    $fatal(1,"packet %0d byte %0d expected %02h got %02h",
                           decoded+1, i, expected[631-i*8 -: 8], actual);
            end
            decoded=decoded+1;
            $display("PASS frame %0d matched all 79 bytes",decoded);
        end
    endtask

    initial begin
        if ($test$plusargs("waves")) begin
            $dumpfile("dump.vcd");
            $dumpvars(0,reset,sample_ready,sample_valid,sequence_number,uart_tx_line,packet_done);
        end
        @(negedge clk);
        abort_and_recover();
        offer(101);
        repeat(12) @(negedge clk);
        abort_and_recover();
        $display("PASS reset during encryption");
        offer(102);
        @(negedge uart_tx_line);
        repeat(435) @(negedge clk);
        abort_and_recover();
        $display("PASS reset during UART start bit");
        fork
            begin
                receive(FRAME_1);
                receive(FRAME_2);
            end
            begin
                offer(103);
                // Valid remains asserted throughout the first transfer.
                offer(104);
                wait(completed==2);
            end
        join
        repeat(40) @(negedge clk);
        if (accepted!=4 || completed!=2 || decoded!=2 || stalled<600000 ||
            outstanding || {sample_ready,packet_done,uart_tx_line}!==3'b101)
            $fatal(1,"Unexpected final counts or state");
        $display("BOUNDARY PASS accepted=%0d aborted=2 completed=%0d stalled_cycles=%0d bytes=158",accepted,completed,stalled);
        $finish;
    end
    initial begin
        #16000000;
        $fatal(1,"Boundary timeout");
    end
endmodule
