module IntMap = Map.Make(Int)

let calc nums greatest =
  let rec make_counts_map nums map =
    match nums with
    | [] -> map
    | num :: rest -> 
      let old_map = make_counts_map rest map in
      IntMap.update num (fun key -> match key with
      | None -> Some 1
      | Some x -> Some (x + 1)
      ) old_map 
  in
  let map = make_counts_map nums IntMap.empty in
  let counts_list = List.sort (fun (num1, count1) (num2, count2) -> (if greatest then -1 else 1) * (compare count1 count2) ) (IntMap.bindings map) in
  match counts_list with
  | [] -> assert false
  | (num, count) :: rest -> num * (
    match rest with
    | [] -> assert false
    | (num, count) :: rest -> num * (
      match rest with
      | [] -> assert false
      | (num, count) :: rest -> num
    )
  )

let part1 nums = calc nums true

let part2 nums = calc nums false

let () =
  let rec read_all_lines ic =
    match In_channel.input_line ic with
    | None -> []
    | Some line -> int_of_string(line) :: read_all_lines ic
  in
  let all_lines = In_channel.with_open_text "input.txt" read_all_lines in
  Printf.printf "Part 1: %i\n" (part1 all_lines);
  Printf.printf "Part 1: %i\n" (part2 all_lines);