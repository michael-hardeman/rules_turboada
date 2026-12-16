package Stacks is

   generic
      type Item is private;
   package Stack_Of is
      procedure Push (Value : Item);
      function Pop return Item;
   end Stack_Of;

   Elaborated : Boolean := False;

   function Report return String;

end Stacks;
