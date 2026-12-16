with Counting;
with Stacks;
with Text_IO;
with Workers;

procedure Units_Test is
   Greeting : Text_IO.File_Type;
   Line     : String (1 .. 80);
   Last     : Natural;

   procedure Check (Name, Actual, Expected : String) is
   begin
      if Actual /= Expected then
         Text_IO.Put_Line (Name & ": '" & Actual & "' is not '" & Expected & "'");
         raise Program_Error;
      end if;
   end Check;
begin
   Check ("generic", Integer'Image (Counting.Total), " 32");
   Check ("subunit", Stacks.Report, "elaborated");
   Check ("task", Integer'Image (Workers.Doubled (21)), " 42");

   Text_IO.Open (Greeting, Text_IO.In_File, "tests/greeting.txt");
   Text_IO.Get_Line (Greeting, Line, Last);
   Check ("data", Line (1 .. Last), "hello");
end Units_Test;
