spacing = section.y + 10;
assert(spacing + section.y <= build_volume.y);
echo(rim_height = rim_h, crest_position = crest, lid_rise = rise, receiver_height = receiver_bead,
     overlap = receiver_bead + rise - rim_gap);
translate([0, spacing/2, 0]) snap_receiver(receiver_bead);
translate([0, -spacing/2, 0]) snap_cover(closed = true);
