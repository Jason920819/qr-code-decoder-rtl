module payload_tb;
    logic clk=0, rst=1, start=0;
    logic [2:0] mask;
    logic [624:0] symbol;
    logic [7:0] data;
    logic valid, busy, done, error;
    logic [624:0] symbol_memory [0:0];
    integer seen;
    qr_v2l_payload dut (.*);
    always #5 clk = !clk;

    task automatic verify(input string path, input string expected, input bit invalid);
        integer cycles;
        begin
            @(negedge clk);
            $readmemb(path,symbol_memory);
            symbol = symbol_memory[0];
            start = 1;
            @(negedge clk);
            start = 0;
            seen = 0;
            cycles = 0;
            while (!done && cycles < 650) begin
                @(negedge clk);
                cycles++;
                if (valid) begin
                    if (seen >= expected.len() || data !== expected[seen])
                        $fatal(1,"Unexpected byte %0d: %h",seen,data);
                    seen++;
                end
            end
            if (!done || error !== invalid || seen != expected.len())
                $fatal(1,"Bad completion: %0d bytes, error=%b",seen,error);
        end
    endtask

    string filename;
    initial begin
        repeat(2) @(negedge clk);
        rst=0;
        for (integer i=0;i<8;i++) begin
            mask=3'(i);
            filename=$sformatf("build/qr_mask_%0d.mem",i);
            verify(filename,"QR RTL!",0);
        end
        mask=0;
        verify("build/qr_invalid.mem","",1);
        verify("build/qr_long.mem","0123456789ABCDEFGHIJKLMNOPQRSTUV",0);
        $display("PASS QR: eight masks, maximum payload, and unsupported mode");
        $finish;
    end
endmodule
