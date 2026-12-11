let take_substring_and_reverse s start length =
  String.init length (fun idx -> s.[start + length - 1 - idx])

let reverse_string s = take_substring_and_reverse s 0 (String.length s)

let get_length_after_extension initial extention_count = initial + (extention_count * (extention_count + 1) / 2)

let get_extensions_required_to_obtain_length initial required = 
  if initial >= required then 0 else
  let rec binary_search lower upper =
    let current = (lower + upper) / 2 in
    if current > max_int/(current + 1) then binary_search lower current else (* avoid overflow *)
    if get_length_after_extension initial current < required then
      binary_search (current + 1) upper
    else
      if get_length_after_extension initial (current - 1) < required then
        current
      else
        binary_search lower current
  in binary_search 0 (required - initial + 1)

let part1 seed start length = 
  let rec step current_string step_num =
    if String.length current_string >= (start + length - 1) then current_string
    else step (current_string ^ take_substring_and_reverse current_string (step_num - 1) step_num) (step_num + 1)
  in
  let long_string = step seed 1 in
  String.sub long_string (start - 1) length

let part2 seed start length =
  let rec calc seed start length =
    let extensions_required = get_extensions_required_to_obtain_length (String.length seed) (start + length - 1) in
    (* Printf.printf "required %i extensions to get length at least %i\n" extensions_required (start + length); *)
    if extensions_required < length then part1 seed start length else
    let obtained_length = get_length_after_extension (String.length seed) extensions_required in
    if start >= obtained_length - extensions_required + 1 then
      calc seed (extensions_required + (obtained_length - (start + length - 1))) length |> reverse_string
    else
      let left = calc seed (extensions_required - 1) (obtained_length - extensions_required + 1 - start) |> reverse_string in
      (* print_endline left; *)
      let right = calc seed (extensions_required + (obtained_length - (start + length - 1))) (start + length - (obtained_length - extensions_required + 1)) |> reverse_string in
      (* print_endline right; *)
      left ^ right
    in calc seed (start + 100000000000000) length

let substring_after s idx = String.sub s idx (String.length s - idx)


let () =
  let parse ic =
    let seed = Option.get @@ In_channel.input_line ic in let seed = substring_after seed 6 in
    let start = Option.get @@ In_channel.input_line ic in let start = substring_after start 16 |> int_of_string in
    let length = Option.get @@ In_channel.input_line ic in let length = substring_after length 17 |> int_of_string in
    (seed, start, length)
  in
  let (seed, start, length) = In_channel.with_open_text "input.txt" parse in
  Printf.printf "part 1: %s\n" (part1 seed start length);
  Printf.printf "part 2: %s\n" (part2 seed start length);