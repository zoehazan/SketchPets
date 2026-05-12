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
let supabaseAnonKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InpneXNzYWhrbXVtamtjdWt6cnp0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzg1MjM0ODcsImV4cCI6MjA5NDA5OTQ4N30._h6Ft7fABnE4J0Qujl5hs-BQSaEMYXEd7kwqAuSX_kk"

let supabase = SupabaseClient(
    supabaseURL: URL(string: "https://zgyssahkmumjkcukzrzt.supabase.co")!,
    supabaseKey: supabaseAnonKey
)
