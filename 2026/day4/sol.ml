module CharSet = Set.Make(Char)
module IntMap = Map.Make(Int)

let try_instruction_count barcode count =
  let rec iter_barcode pos bucket_mapping =
    if pos = String.length barcode then
      true
    else
      match barcode.[pos] with
      | '?' -> iter_barcode (pos + 1) bucket_mapping
      | c -> let bucket = (pos mod count) in
        match IntMap.find_opt bucket bucket_mapping with
        | None -> iter_barcode (pos + 1) (IntMap.add bucket c bucket_mapping)
        | Some c2 -> 
          if c = c2 then
            iter_barcode (pos + 1) bucket_mapping
          else
            false
  in iter_barcode 0 IntMap.empty

let get_fewest_instructions barcode =
  let char_set = String.fold_left (fun set char -> if char != '?' then CharSet.add char set else set) CharSet.empty barcode in
  let min_possible = max 1 (CharSet.cardinal char_set) in
  let max_required = String.length barcode in
  let possible_counts = Seq.init (max_required - min_possible) (fun x -> x + min_possible) in
  match Seq.find (fun count -> try_instruction_count barcode count) possible_counts with
  | Some count -> count
  | None -> max_required

let part1 lines =
  List.fold_left ( fun acc x -> acc + get_fewest_instructions x ) 0 lines

let part2 lines =
  get_fewest_instructions @@ List.fold_left ( ^ ) "" lines

let () =
  let rec read_all_lines ic =
    match In_channel.input_line ic with
    | None -> []
    | Some line -> line :: read_all_lines ic
  in
  let lines = In_channel.with_open_text "input.txt" read_all_lines in
  Printf.printf "Part 1: %i\n" (part1 lines);
  Printf.printf "Part 2: %i\n" (part2 lines)