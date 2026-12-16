package body Workers is
   task Worker is
      entry Start (Value : Integer);
      entry Finish (Value : out Integer);
   end Worker;

   task body Worker is
      Held : Integer;
   begin
      accept Start (Value : Integer) do
         Held := Value;
      end Start;
      accept Finish (Value : out Integer) do
         Value := Held * 2;
      end Finish;
   end Worker;

   function Doubled (Value : Integer) return Integer is
      Result : Integer;
   begin
      Worker.Start (Value);
      Worker.Finish (Result);
      return Result;
   end Doubled;
end Workers;
