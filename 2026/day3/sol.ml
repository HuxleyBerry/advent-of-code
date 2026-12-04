let tree_at grid x y = grid.(y).[x] = '#'

let in_grid width height x y = 0 <= x && x < width && 0 <= y && y < height

let part1 grid width height =
  let x_seq = Seq.init width Fun.id in
  let y_seq = Seq.init height Fun.id in
  Seq.fold_left (fun acc x_idx -> 
    Seq.fold_left (
      fun acc y_idx ->
        if not (tree_at grid x_idx y_idx) then acc
        else
          let max_width = min (width - x_idx - 1) (height - y_idx - 1) in
          let x_seq2 = Seq.init max_width (fun x -> x_idx + x + 1) in
          Seq.fold_left (
            fun acc x_idx2 ->
              let y_idx2 = y_idx + (x_idx2 - x_idx) in
              if tree_at grid x_idx2 y_idx && tree_at grid x_idx2 y_idx2 && tree_at grid x_idx y_idx2 then acc + 1 else acc
          ) acc x_seq2
      ) acc y_seq
  ) 0 x_seq

let part2 grid width height =
  let locations = Seq.fold_lefti (
    fun acc y_idx row_string -> Seq.fold_lefti (fun acc x_idx char -> if tree_at grid x_idx y_idx then (x_idx, y_idx) :: acc else acc) acc (String.to_seq row_string)
  ) [] (Array.to_seq grid) in
  let rec iter_locations remaining_locations acc =
    match remaining_locations with
    | [] -> acc
    | (x, y) :: rest -> iter_locations rest (List.fold_left (
      fun acc (x2, y2) -> 
        if x2 < x then acc else
          let (x3, y3) = (x2 - (y2 - y), y2 + (x2 - x)) in
          let (x4, y4) = (x - (y2 - y), y + (x2 - x)) in
          if in_grid width height x3 y3 && in_grid width height x4 y4 && tree_at grid x3 y3 && tree_at grid x4 y4 then
            acc + 1
          else 
            acc
      ) acc rest)
  in iter_locations locations 0



let () =
  let rec read_file ic = 
    match In_channel.input_line ic with
    | None -> []
    | Some line -> line :: (read_file ic)
  in
  let grid = In_channel.with_open_text "input.txt" (fun x -> Array.of_list (read_file x) ) in
  let width = String.length grid.(0) in
  let height = Array.length grid in
  Printf.printf "part 1: %i\n" (part1 grid width height);
  Printf.printf "part 2: %i\n" (part2 grid width height)