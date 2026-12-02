let get_index_from_waypoint waypoint =
  let order = "roygbv" in
  String.index order waypoint

let part1 input =
  let rec calc input input_idx pos =
    if String.length input > input_idx then
      let waypoint_idx = get_index_from_waypoint input.[input_idx] in
      calc input (input_idx + 1) (pos + 6 + ((waypoint_idx - pos - 6) mod 6))
    else
      pos
  in calc input 0 0

let make_counts_array input =
  let counts = Array.init 6 (fun i -> 0) in
  String.iter (fun c -> counts.(get_index_from_waypoint c) <- (counts.(get_index_from_waypoint c) + 1)) input;
  counts

let part2 input =
  let counts = make_counts_array input in
  let rec calc pos next_pos started =
    if next_pos = 0 && started then
      0
    else if counts.(next_pos) > 0 then
      ((next_pos - pos + 5) mod 6) + 1 + 6 * (counts.(next_pos) - 1) + calc next_pos ((next_pos + 5) mod 6) true
    else
      calc pos ((next_pos + 5) mod 6) true
  in calc 0 0 false


let () =
  let input = In_channel.with_open_text "input.txt" (In_channel.input_all) in
  Printf.printf "part 1: %i\n" (part1 input);
  Printf.printf "part 2: %i\n" (part2 input)