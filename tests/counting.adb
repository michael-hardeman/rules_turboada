with Stacks;
pragma Elaborate (Stacks);
package body Counting is
   package Integers is new Stacks.Stack_Of (Integer);

   function Total return Integer is
      First : Integer;
   begin
      Integers.Push (2);
      Integers.Push (3);
      First := Integers.Pop;
      return First * 10 + Integers.Pop;
   end Total;
end Counting;
