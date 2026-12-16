--  A subunit.
separate (Stacks)
function Report return String is
begin
   if Elaborated then
      return "elaborated";
   else
      return "not elaborated";
   end if;
end Report;
