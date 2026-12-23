# Two-minute demonstration

**Application.** A controller offers a signed sensor reading and metadata. The IP accepts it on a rising edge with `sample_valid && sample_ready`. The transmitter sends the authenticated telemetry frame over UART. A software receiver checks framing and CRC, verifies the GCM tag and then decodes the reading. The project uses simulated inputs and public test keys.

1. Open [the Xcelium results](../reports/xcelium_excerpt.log). Point out sample 2 at −5.25 °C. Show sample 3 with bad CRC and authentication skipped. Sample 4 proves the next packet can be delivered. Sample 5 has a good CRC and a different host key, so authentication fails. A PASS on a rejection means the receiver withheld the data as required.
2. Open [the reset and backpressure results](../reports/ports_boundary.log). Resets interrupt encryption and the first UART character. The next two completed frames match 158 expected bytes. A new request waits while the transmitter is busy. Show the same test in [the mapped simulation](../reports/gates_boundary.log).
3. Explain what the metrics mean. The nine bins cover three signs and three delivery outcomes. The 98.54% figure measures the Verilator RTL line points. Six points remain uncovered. Neither metric means every state, transition or input has been tested.
4. Walk through the first [hold violation](timing.md). The original arriving data was 159 ps early. Physical hold repair consumed cell area. The clock target stayed at 100 MHz.

5. Show the [physical debugging example](postroute.md). An independent GDS rule check caught a clock antenna violation. Moving three wire sections to another layer reduced both area ratios below the deck threshold. Show the final timing reports and the path through the byte selector and CRC logic.

**If asked where the receiver lives**, explain that the silicon block is a transmitter. The SystemVerilog testbench and Python host model exercise the receiving end. Key provisioning, IV uniqueness across power cycles, replay tracking, sensor scheduling and board I/O belong to the surrounding system.
