// Store a randomized switch request together with both observed output channels.
class switch_item;
  rand bit [ 7:0] addr;  // Random destination address.
  rand bit [15:0] data;  // Random data payload.

  // Observed response pairs from both output ports.
  bit [ 7:0] addr_a;
  bit [15:0] data_a;
  bit [ 7:0] addr_b;
  bit [15:0] data_b;

  // Identify the reporting component and display the complete transaction.
  function void print(  /* Transaction source */ string tag = "");
    $display("T=%0t %s addr=0x%0h data=0x%0h addr_a=0x%0h data_a=0x%0h addr_b=0x%0h data_b=0x%0h", $time, tag, addr,
             data, addr_a, data_a, addr_b, data_b);
  endfunction
endclass : switch_item
