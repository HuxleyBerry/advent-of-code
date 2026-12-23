type condition = NoCondition | Less of int | Greater of int
type instruction = Add of int | SubtractFrom of int

let parse_line line =
  let split_line = String.split_on_char ' ' line in
  let instruction_type = if List.nth split_line 3 = "+" then Add (List.nth split_line 4 |> int_of_string) else SubtractFrom (List.nth split_line 2 |> int_of_string) in
  let condition = if List.length split_line = 5 then NoCondition else
  if List.nth split_line 7 = "<" then Less (List.nth split_line 8 |> int_of_string) else Greater (List.nth split_line 8 |> int_of_string) in
  (instruction_type, condition)

let execute_instruction current instruction =
  let should_apply = match instruction with
  | _, NoCondition -> true
  | _, Less num -> current < num
  | _, Greater num -> current > num
  in
  if should_apply then match instruction with
  | Add num, _ -> current + num
  | SubtractFrom num, _ -> num - current
  else current

let execute_instruction_list = List.fold_left (execute_instruction)

let part1 instructions = execute_instruction_list 2026 instructions

let get_number_preimage_no_condition num instruction =
  match instruction with
  | Add num1 -> num - num1
  | SubtractFrom num1 -> num1 - num

let get_range_preimage_no_condition (lower, upper) instruction =
  match instruction with
  | Add _ -> (get_number_preimage_no_condition lower instruction, get_number_preimage_no_condition upper instruction)
  | SubtractFrom _ -> (get_number_preimage_no_condition upper instruction, get_number_preimage_no_condition lower instruction)

let get_range_preimage (lower, upper) (instruction, condition) =
  match condition with
  | NoCondition -> (Some (get_range_preimage_no_condition (lower, upper) instruction), None)
  | Less num ->
    let lower_preimage, upper_preimage = get_range_preimage_no_condition (lower, upper) instruction in
    let upper_preimage_bounded = min upper_preimage (num - 1) in
    let instruction_applying_range = if upper_preimage_bounded >= lower_preimage then Some (lower_preimage, upper_preimage_bounded) else None in
    let lower_bounded = max lower num in
    let instruction_skipping_range = if lower_bounded <= upper then Some (lower_bounded, upper) else None in
    (instruction_applying_range, instruction_skipping_range)
  | Greater num -> 
    let lower_preimage, upper_preimage = get_range_preimage_no_condition (lower, upper) instruction in
    let lower_preimage_bounded = max lower_preimage (num + 1) in
    let instruction_applying_range = if lower_preimage_bounded <= upper_preimage then Some (lower_preimage_bounded, upper_preimage) else None in
    let upper_bounded = min upper num in
    let instruction_skipping_range =  if upper_bounded >= lower then Some (lower, upper_bounded) else None in
    (instruction_applying_range, instruction_skipping_range)

let get_preimages_of_sorted_range_list range_list (instruction, condition) =
  let rec iter remaining applying_list skipping_list =
    match remaining with
    | [] -> applying_list, skipping_list
    | range :: rest ->
      let (applying_preimage, skipping_preimage) = get_range_preimage range (instruction, condition) in
      let new_applying_list = match applying_preimage with
      | None -> applying_list
      | Some range -> range :: applying_list
      in
      let new_skipping_list = match skipping_preimage with
      | None -> skipping_list
      | Some range -> range :: skipping_list
      in iter rest new_applying_list new_skipping_list
  in
  let (applying_list, skipping_list) = iter range_list [] [] in
  match instruction with
  | Add _ -> (List.rev applying_list, List.rev skipping_list)
  | SubtractFrom _ -> (applying_list, List.rev skipping_list)

let merge_lists_of_sorted_ranges ranges_left ranges_right =
  let rec calc ranges_left_remaining ranges_right_remaining = (* not tail recursive to avoid reversing *)
    match ranges_left_remaining with
    | [] -> ranges_right_remaining
    | (rll, rlu) :: ranges_left_rest ->
      match ranges_right_remaining with
      | [] -> ranges_left_remaining
      | (rrl, rru) :: ranges_right_rest ->
        if rlu < rrl - 1 then
          (rll, rlu) :: calc ranges_left_rest ranges_right_remaining
        else if rll > rru + 1 then
          (rrl, rru) :: calc ranges_left_remaining ranges_right_rest
        else
          (min rll rrl, max rlu rru) :: calc ranges_left_rest ranges_right_rest
  in calc ranges_left ranges_right

let test_range_list ranges = 
  let rec calc remaining_ranges =
    match remaining_ranges with
    | (a,b) :: (c,d) :: rest -> if a > b || c > d || b >= c then raise (Failure (Printf.sprintf "(%i, %i) (%i %i)" a b c d)) else calc ((c,d) :: rest)
    | _ -> ()
  in calc ranges

let test_range_maps_correctly instructions ranges target =
  List.iter (fun (a, b) -> if execute_instruction_list a instructions <> target then raise (Failure (Printf.sprintf "lower range end %i doesn't map to %i" a target)) 
    else if execute_instruction_list b instructions <> target then raise (Failure (Printf.sprintf "upper range end %i doesn't map to %i" b target))) ranges;
  ()

let part2 instructions =
  let initial_ranges = [(2026, 2026)] in
  let final_ranges = List.fold_right (
    fun (instruction, condition) current_ranges -> 
      let (applying_list, skipping_list) = get_preimages_of_sorted_range_list current_ranges (instruction, condition) in
      merge_lists_of_sorted_ranges applying_list skipping_list
    ) instructions initial_ranges
  in
  (* test_range_list final_ranges;
  test_range_maps_correctly instructions final_ranges 2026; *)
  List.fold_left (fun acc (a,b) -> acc + (b - a) + 1) 0 final_ranges

let () =
  let rec parse ic =
    match In_channel.input_line ic with
    | None -> []
    | Some line -> parse_line line :: parse ic
  in
  let instructions = In_channel.with_open_text "input.txt" parse in
  Printf.printf "part 1: %i\n" (part1 instructions);
  Printf.printf "part 2: %i\n" (part2 instructions)