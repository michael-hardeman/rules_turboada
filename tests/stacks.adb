with Stacks.Limits;

package body Stacks is

   package body Stack_Of is
      Items : array (1 .. Stacks.Limits.Depth) of Item;
      Top   : Natural := 0;

      procedure Push (Value : Item) is
      begin
         Top := Top + 1;
         Items (Top) := Value;
      end Push;

      function Pop return Item is
      begin
         Top := Top - 1;
         return Items (Top + 1);
      end Pop;
   end Stack_Of;

   function Report return String is separate;

begin
   Elaborated := True;
end Stacks;
