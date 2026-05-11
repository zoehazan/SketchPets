//
//  SupabaseManager.swift
//  SketchPets
//
//  Created by Zoe Hazan on 5/11/26.
//

import Foundation
import Supabase

// These are Supabase publishable keys — safe to include in client code.
// Protection comes from Row Level Security rules in Supabase, not key secrecy.
let supabase = SupabaseClient(
    supabaseURL: URL(string: "https://zgyssahkmumjkcukzrzt.supabase.co")!,
    supabaseKey: "sb_publishable_Dg1UKtuurbveedp3cX-INw_jtSRv10_"
)
