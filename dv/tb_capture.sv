`timescale 1ns/1ps
// Observe the stimulus and the serial pin independently of the SV scoreboard.
// The Python receiver checks these bytes before and after host-side faults.
module tb_capture;
    tb_asic_telemetry #(.DUMP_WAVES(1'b0)) t();
    localparam realtime BIT_TIME = 1.0e9 / 115200.0;
    integer count=0;
    initial begin : capture
        logic [631:0] raw;
        logic [31:0] seq, stamp, src;
        logic [15:0] status;
        logic signed [15:0] temperature;
        integer mode;
        repeat (20) begin
            do @(posedge t.clk); while (t.reset || !t.sample_ready || !t.sample_valid);
            seq = t.sequence_number;
            stamp = t.timestamp_ms;
            src = t.sensor_id;
            temperature = t.temperature_centi_c;
            status = t.sensor_status;
            mode = int'(t.test_mode);
            for (integer i=0; i<79; i++) begin
                @(negedge t.uart_tx_line);
                #(BIT_TIME/2.0);
                if (t.uart_tx_line !== 0) $fatal(1,"Start bit at byte %0d",i);
                for (integer b=0; b<8; b++) begin
                    #(BIT_TIME);
                    raw[624-8*i+b] = t.uart_tx_line;
                end
                #(BIT_TIME);
                if (t.uart_tx_line !== 1) $fatal(1,"Stop bit at byte %0d",i);
            end
            count = count+1;
            $display("WIRE %0d,%0d,%0d,%0d,%0d,%0d,%0158h",seq,stamp,src,temperature,status,mode,raw);
        end
    end
    final if (count!=20) $error("Incomplete serial capture");
endmodule
