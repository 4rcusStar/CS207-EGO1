`timescale 1ns/1ps
module tb;
    reg clk=0, rst_n=0;
    reg [4:0] key=0;
    reg [3:0] sw=0;
    wire [15:0] led;
    wire [7:0] an,l,r;
    top #(.FILTER(4),.SCAN(3),.FLASH(4)) dut(clk,rst_n,key,sw,led,an,l,r);
    always #5 clk=~clk;
    integer checks=0;
    task automatic verify(input logic ok,input string msg);
        checks++;
        if(ok!==1) $fatal(1,"%s at %t led=%h digits=%h",msg,$time,led,dut.digits);
    endtask
    task automatic pause(input integer n);
        repeat(n) @(negedge clk);
    endtask
    task automatic clear_game;
        rst_n=0; pause(5); rst_n=1; pause(6);
        verify(dut.digits===32'hffffffff && led==4,"reset");
    endtask
    task automatic push(input integer k);
        key=1<<k; pause(20); key=0; pause(10);
    endtask
    task automatic enter(input integer v);
        sw=v; pause(4); push(0);
    endtask
    integer i,j,h,t,dist_x,dist_y;
    reg [7:0] expected;
    reg [35:0] orig;
    initial begin
        clear_game();
        key=1; pause(2); key=0; pause(8);
        verify(dut.core.count==0,"bounce");
        enter(10); verify(dut.digits==32'hefffffff,"range");
        enter(1); enter(1); verify(dut.digits==32'h1effffff,"duplicate");
        for(i=2;i<=7;i++) enter(i);
        enter(0); enter(0);
        verify(led[7:4]==15 && dut.core.count==8,"ninth duplicate");
        enter(8); verify(dut.digits==32'h1234567f && led==16'h0084,"entry");
        push(1); verify(led==16'h0b84,"hints");
        push(1); enter(4);
        verify(led[15:8]==1 && dut.core.error,"illegal");
        pause(16); verify(led[0]===dut.ticks[4],"flash");
        push(2); verify(led==16'h0084,"undo invalid");
        enter(8); verify(led==16'h1005,"win");
        repeat(32) begin
            pause(1);
            case(an)
                8'h88: verify({l,r}==16'h60b6,"digits 1/5");
                8'h44: verify({l,r}==16'hdabe,"digits 2/6");
                8'h22: verify({l,r}==16'hf2e0,"digits 3/7");
                8'h11: verify({l,r}==16'h66fe,"digits 4/8");
                default: verify(an==0,"scan");
            endcase
        end
        push(2); verify(led==16'h0084,"undo win");
        repeat(12) enter(0);
        repeat(5) begin enter(7); enter(7); end
        enter(8); enter(1);
        verify(dut.digits==32'h11ffff12 && led==16'hbc05,"decimal");
        clear_game();
        push(4); push(3); verify(led==16'h0b82,"demo 1");
        push(1); verify(led==16'h0082,"demo stats");
        push(3); push(1); verify(led[15:1]==(16'h0182>>1),"demo 2");
        push(3); verify(led==16'h0503,"demo 3");
        push(3); verify(dut.digits==32'h01ffff01 && led==16'h1103,"demo 4");
        push(3); verify(led==0 && dut.digits==32'hffffffff,"demo 5");
        push(4); verify(led==4,"exit demo");
        for(h=0;h<9;h++) begin
            clear_game();
            expected=0;
            for(j=0;j<9;j++) begin
                t=(j-h+9)%9;
                enter(t);
                dist_x=j%3-h%3; dist_y=j/3-h/3;
                if(dist_x*dist_x+dist_y*dist_y==1) expected[8-t]=1;
            end
            push(1);
            verify(led[15:8]==expected,"geometry");
            orig=dut.core.board;
            if(orig==36'h123456780) verify(led[0],"initial win");
            else for(i=1;i<=8;i++) begin
                enter(i);
                verify(dut.core.good==expected[8-i] && dut.core.bad==!expected[8-i],"counts");
                verify(dut.core.board[35-h*4 -:4]==(expected[8-i]?i:0),"swap");
                push(2);
                verify(dut.core.board==orig,"restore");
            end
        end
        clear_game();
        for(i=1;i<=8;i++) enter(i);
        enter(0);
        verify(led==16'h0005,"won at initialization");
        enter(0);
        verify(dut.digits==32'h00ffff00,"zero moves");
        clear_game();
        for(i=1;i<=7;i++) enter(i);
        enter(0); enter(8);
        repeat(100) enter(15);
        verify(dut.core.bad==99 && led[15:8]==3,"saturation");
        enter(8); enter(0);
        verify(dut.digits==32'h01ffff99,"saturated score");
        clear_game();
        $display("PASS %0d checks",checks);
        $finish;
    end
endmodule
