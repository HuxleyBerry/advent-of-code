module IntSet = Set.Make(Int)

type button = Append of int | Multiply of int | Divide of int | Replace of (char * char) | Octal | Strip

let parse_button s =
  match s with
  | "bksp" -> Strip
  | "oct" -> Octal
  | _ ->
    if s.[0] = '*' then
      Multiply (int_of_string @@ String.sub s 1 (String.length s - 1))
    else if s.[0] = '/' then
      Divide (int_of_string @@ String.sub s 1 (String.length s - 1))
    else match String.index_opt s '-' with
    | Some idx -> assert (String.length s = 4); Replace (s.[0], s.[3])
    | None -> Append (int_of_string s)

let rec to_octal num =
  if num < 8 then
    num
  else
    (num mod 8) + 10 * (to_octal (num/8))

let apply_button button num =
  match button with
  | Append x -> num * 10 + x
  | Multiply x -> num * x
  | Divide x -> num / x
  | Replace (a, b) -> String.map (fun x -> if x = a then b else x) (string_of_int num) |> int_of_string
  | Octal -> to_octal num
  | Strip -> num/10

let try_buttons is_part_one buttons =
  let rec dfs current depth visited =
    if is_part_one && depth = 3 then visited else
    let rec iter_children button_selection visited = 
      match button_selection with
      | [] -> visited
      | button :: rest ->
      let result = (apply_button button current) in
      if not is_part_one && (IntSet.mem result visited || result >= 10000) then 
        iter_children rest visited
      else
        iter_children rest (dfs result (depth + 1) (IntSet.add result visited))
    in iter_children buttons visited
  in 
  let visited_set = dfs 0 0 IntSet.empty in
  IntSet.fold ( + ) visited_set 0

let part1 = try_buttons true
let part2 = try_buttons false

let () =
  let read ic = match In_channel.input_line ic with
  | None -> assert false
  | Some line -> List.map (fun s -> String.sub s 1 (String.length s - 2) |> parse_button) (String.split_on_char ' ' line) 
in
  let buttons = In_channel.with_open_text "input.txt" read in
  Printf.printf "Part 1: %i\n" (part1 buttons);
  Printf.printf "Part 2: %i\n" (part2 buttons);