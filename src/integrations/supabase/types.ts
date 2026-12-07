export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export type Database = {
  // Allows to automatically instantiate createClient with right options
  // instead of createClient<Database, { PostgrestVersion: 'XX' }>(URL, KEY)
  __InternalSupabase: {
    PostgrestVersion: "17.1"
  }
  public: {
    Tables: {
      attendance: {
        Row: {
          event_id: string
          id: string
          scanned_at: string
          scanned_by: string
          student_id: string
          ticket_id: string
        }
        ComputedFields: never
        Insert: {
          event_id: string
          id?: string
          scanned_at?: string
          scanned_by: string
          student_id: string
          ticket_id: string
        }
        Update: {
          event_id?: string
          id?: string
          scanned_at?: string
          scanned_by?: string
          student_id?: string
          ticket_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "attendance_event_id_fkey"
            columns: ["event_id"]
            isOneToOne: false
            referencedRelation: "events"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "attendance_scanned_by_fkey"
            columns: ["scanned_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "attendance_student_id_fkey"
            columns: ["student_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "attendance_ticket_id_fkey"
            columns: ["ticket_id"]
            isOneToOne: true
            referencedRelation: "tickets"
            referencedColumns: ["id"]
          },
        ]
      }
      event_feedback: {
        Row: {
          ambience_rating: number
          created_at: string
          event_id: string
          id: string
          improvements: string
          student_id: string
          ticket_id: string
          vibe_rating: number
        }
        ComputedFields: never
        Insert: {
          ambience_rating: number
          created_at?: string
          event_id: string
          id?: string
          improvements?: string
          student_id: string
          ticket_id: string
          vibe_rating: number
        }
        Update: {
          ambience_rating?: number
          created_at?: string
          event_id?: string
          id?: string
          improvements?: string
          student_id?: string
          ticket_id?: string
          vibe_rating?: number
        }
        Relationships: [
          {
            foreignKeyName: "event_feedback_event_id_fkey"
            columns: ["event_id"]
            isOneToOne: false
            referencedRelation: "events"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "event_feedback_student_id_fkey"
            columns: ["student_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "event_feedback_ticket_id_fkey"
            columns: ["ticket_id"]
            isOneToOne: true
            referencedRelation: "tickets"
            referencedColumns: ["id"]
          },
        ]
      }
      events: {
        Row: {
          cancellation_cutoff_at: string
          capacity: number
          category: string
          created_at: string
          description: string
          ends_at: string
          event_type: string
          id: string
          image_url: string | null
          organizer_id: string | null
          price_pkr: number
          sales_cutoff_at: string
          seats_sold: number
          starts_at: string
          status: string
          title: string
          university_id: string
          updated_at: string
          venue: string
        }
        ComputedFields: never
        Insert: {
          cancellation_cutoff_at: string
          capacity: number
          category: string
          created_at?: string
          description?: string
          ends_at: string
          event_type: string
          id?: string
          image_url?: string | null
          organizer_id?: string | null
          price_pkr?: number
          sales_cutoff_at: string
          seats_sold?: number
          starts_at: string
          status?: string
          title: string
          university_id: string
          updated_at?: string
          venue: string
        }
        Update: {
          cancellation_cutoff_at?: string
          capacity?: number
          category?: string
          created_at?: string
          description?: string
          ends_at?: string
          event_type?: string
          id?: string
          image_url?: string | null
          organizer_id?: string | null
          price_pkr?: number
          sales_cutoff_at?: string
          seats_sold?: number
          starts_at?: string
          status?: string
          title?: string
          university_id?: string
          updated_at?: string
          venue?: string
        }
        Relationships: [
          {
            foreignKeyName: "events_organizer_id_fkey"
            columns: ["organizer_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "events_university_id_fkey"
            columns: ["university_id"]
            isOneToOne: false
            referencedRelation: "universities"
            referencedColumns: ["id"]
          },
        ]
      }
      profiles: {
        Row: {
          contact_name: string | null
          created_at: string
          email: string
          full_name: string
          id: string
          organizer_approved: boolean
          profile_photo_path: string | null
          society_name: string | null
          student_id: string | null
          student_id_card_path: string | null
          university_id: string
          updated_at: string
        }
        ComputedFields: never
        Insert: {
          contact_name?: string | null
          created_at?: string
          email: string
          full_name?: string
          id: string
          organizer_approved?: boolean
          profile_photo_path?: string | null
          society_name?: string | null
          student_id?: string | null
          student_id_card_path?: string | null
          university_id: string
          updated_at?: string
        }
        Update: {
          contact_name?: string | null
          created_at?: string
          email?: string
          full_name?: string
          id?: string
          organizer_approved?: boolean
          profile_photo_path?: string | null
          society_name?: string | null
          student_id?: string | null
          student_id_card_path?: string | null
          university_id?: string
          updated_at?: string
        }
        Relationships: [
          {
            foreignKeyName: "profiles_university_id_fkey"
            columns: ["university_id"]
            isOneToOne: false
            referencedRelation: "universities"
            referencedColumns: ["id"]
          },
        ]
      }
      refunds: {
        Row: {
          amount_pkr: number
          completed_at: string | null
          event_id: string
          id: string
          reference: string
          requested_at: string
          status: string
          student_id: string
          ticket_id: string
        }
        ComputedFields: never
        Insert: {
          amount_pkr: number
          completed_at?: string | null
          event_id: string
          id?: string
          reference: string
          requested_at?: string
          status?: string
          student_id: string
          ticket_id: string
        }
        Update: {
          amount_pkr?: number
          completed_at?: string | null
          event_id?: string
          id?: string
          reference?: string
          requested_at?: string
          status?: string
          student_id?: string
          ticket_id?: string
        }
        Relationships: [
          {
            foreignKeyName: "refunds_event_id_fkey"
            columns: ["event_id"]
            isOneToOne: false
            referencedRelation: "events"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "refunds_student_id_fkey"
            columns: ["student_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "refunds_ticket_id_fkey"
            columns: ["ticket_id"]
            isOneToOne: true
            referencedRelation: "tickets"
            referencedColumns: ["id"]
          },
        ]
      }
      tickets: {
        Row: {
          checked_in_at: string | null
          complimentary_reason: string | null
          created_at: string
          event_id: string
          id: string
          issued_by: string | null
          status: string
          student_id: string
          ticket_type: string
        }
        ComputedFields: never
        Insert: {
          checked_in_at?: string | null
          complimentary_reason?: string | null
          created_at?: string
          event_id: string
          id?: string
          issued_by?: string | null
          status?: string
          student_id: string
          ticket_type?: string
        }
        Update: {
          checked_in_at?: string | null
          complimentary_reason?: string | null
          created_at?: string
          event_id?: string
          id?: string
          issued_by?: string | null
          status?: string
          student_id?: string
          ticket_type?: string
        }
        Relationships: [
          {
            foreignKeyName: "tickets_event_id_fkey"
            columns: ["event_id"]
            isOneToOne: false
            referencedRelation: "events"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tickets_issued_by_fkey"
            columns: ["issued_by"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "tickets_student_id_fkey"
            columns: ["student_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
        ]
      }
      transactions: {
        Row: {
          amount_pkr: number
          completed_at: string | null
          created_at: string
          detail: string | null
          event_id: string
          id: string
          payment_method: string | null
          provider: string
          reference: string
          status: string
          student_id: string
          ticket_id: string | null
          transaction_type: string
        }
        ComputedFields: never
        Insert: {
          amount_pkr: number
          completed_at?: string | null
          created_at?: string
          detail?: string | null
          event_id: string
          id?: string
          payment_method?: string | null
          provider?: string
          reference: string
          status: string
          student_id: string
          ticket_id?: string | null
          transaction_type: string
        }
        Update: {
          amount_pkr?: number
          completed_at?: string | null
          created_at?: string
          detail?: string | null
          event_id?: string
          id?: string
          payment_method?: string | null
          provider?: string
          reference?: string
          status?: string
          student_id?: string
          ticket_id?: string | null
          transaction_type?: string
        }
        Relationships: [
          {
            foreignKeyName: "transactions_event_id_fkey"
            columns: ["event_id"]
            isOneToOne: false
            referencedRelation: "events"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "transactions_student_id_fkey"
            columns: ["student_id"]
            isOneToOne: false
            referencedRelation: "profiles"
            referencedColumns: ["id"]
          },
          {
            foreignKeyName: "transactions_ticket_id_fkey"
            columns: ["ticket_id"]
            isOneToOne: false
            referencedRelation: "tickets"
            referencedColumns: ["id"]
          },
        ]
      }
      universities: {
        Row: {
          created_at: string
          email_domains: string[]
          id: string
          is_active: boolean
          name: string
          slug: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          email_domains?: string[]
          id?: string
          is_active?: boolean
          name: string
          slug: string
        }
        Update: {
          created_at?: string
          email_domains?: string[]
          id?: string
          is_active?: boolean
          name?: string
          slug?: string
        }
        Relationships: []
      }
      user_roles: {
        Row: {
          created_at: string
          id: string
          role: Database["public"]["Enums"]["app_role"]
          user_id: string
        }
        ComputedFields: never
        Insert: {
          created_at?: string
          id?: string
          role: Database["public"]["Enums"]["app_role"]
          user_id: string
        }
        Update: {
          created_at?: string
          id?: string
          role?: Database["public"]["Enums"]["app_role"]
          user_id?: string
        }
        Relationships: []
      }
    }
    Views: {
      [_ in never]: never
    }
    Functions: {
      book_event_ticket: {
        Args: { p_event_id: string; p_method?: string }
        Returns: string
      }
      can_view_attendee: { Args: { _student_id: string }; Returns: boolean }
      cancel_ticket: { Args: { p_ticket_id: string }; Returns: Json }
      check_in_ticket: {
        Args: { p_event_id: string; p_ticket_id: string }
        Returns: Json
      }
      current_user_has_role: {
        Args: { _role: Database["public"]["Enums"]["app_role"] }
        Returns: boolean
      }
      issue_complimentary_ticket: {
        Args: {
          p_event_id: string
          p_note?: string
          p_reason: string
          p_student_email: string
        }
        Returns: string
      }
      list_event_scan_tickets: {
        Args: { p_event_id: string }
        Returns: {
          profile_photo_path: string
          student_name: string
          student_number: string
          ticket_id: string
          ticket_status: string
        }[]
      }
      record_mock_payment_failure: {
        Args: { p_detail: string; p_event_id: string; p_method: string }
        Returns: string
      }
      set_organizer_approval: {
        Args: { p_approved: boolean; p_user_id: string }
        Returns: boolean
      }
      settle_mock_refund: { Args: { p_refund_id: string }; Returns: boolean }
      submit_event_feedback: {
        Args: {
          p_ambience_rating: number
          p_improvements?: string
          p_ticket_id: string
          p_vibe_rating: number
        }
        Returns: string
      }
    }
    Enums: {
      app_role: "student" | "organizer" | "admin" | "super_admin"
    }
    CompositeTypes: {
      [_ in never]: never
    }
  }
}

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] &
        DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] &
        DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R
      }
      ? R
      : never
    : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I
      }
      ? I
      : never
    : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U
      }
      ? U
      : never
    : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends {
  schema: keyof DatabaseWithoutInternals
}
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never

export const Constants = {
  public: {
    Enums: {
      app_role: ["student", "organizer", "admin", "super_admin"],
    },
  },
} as const
