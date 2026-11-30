export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[];

export type Database = {
  public: {
    Tables: {
      affiliations: {
        Row: {
          created_at: string;
          from_connection_id: string;
          id: string;
          is_current: boolean;
          kind: Database["public"]["Enums"]["affiliation_kind"];
          notes: string | null;
          role: string | null;
          to_connection_id: string;
          updated_at: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          from_connection_id: string;
          id?: string;
          is_current?: boolean;
          kind?: Database["public"]["Enums"]["affiliation_kind"];
          notes?: string | null;
          role?: string | null;
          to_connection_id: string;
          updated_at?: string;
          workspace_id: string;
        };
        Update: {
          created_at?: string;
          from_connection_id?: string;
          id?: string;
          is_current?: boolean;
          kind?: Database["public"]["Enums"]["affiliation_kind"];
          notes?: string | null;
          role?: string | null;
          to_connection_id?: string;
          updated_at?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "affiliations_workspace_id_from_connection_id_fkey";
            columns: ["workspace_id", "from_connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["workspace_id", "id"];
          },
          {
            foreignKeyName: "affiliations_workspace_id_to_connection_id_fkey";
            columns: ["workspace_id", "to_connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["workspace_id", "id"];
          },
        ];
      };
      app_admins: {
        Row: {
          created_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          user_id: string;
        };
        Update: {
          created_at?: string;
          user_id?: string;
        };
        Relationships: [];
      };
      app_moderators: {
        Row: {
          granted_at: string;
          granted_by: string | null;
          user_id: string;
          welcomed_at: string | null;
        };
        ComputedFields: never;
        Insert: {
          granted_at?: string;
          granted_by?: string | null;
          user_id: string;
          welcomed_at?: string | null;
        };
        Update: {
          granted_at?: string;
          granted_by?: string | null;
          user_id?: string;
          welcomed_at?: string | null;
        };
        Relationships: [];
      };
      changelog_seen: {
        Row: {
          seen_on: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          seen_on: string;
          user_id: string;
        };
        Update: {
          seen_on?: string;
          user_id?: string;
        };
        Relationships: [];
      };
      connection_band_details: {
        Row: {
          archived_at: string | null;
          connection_id: string;
          email: string | null;
          notes: string | null;
          phone: string | null;
          played_together: boolean;
          status: Database["public"]["Enums"]["connection_status"] | null;
          updated_at: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          archived_at?: string | null;
          connection_id: string;
          email?: string | null;
          notes?: string | null;
          phone?: string | null;
          played_together?: boolean;
          status?: Database["public"]["Enums"]["connection_status"] | null;
          updated_at?: string;
          workspace_id: string;
        };
        Update: {
          archived_at?: string | null;
          connection_id?: string;
          email?: string | null;
          notes?: string | null;
          phone?: string | null;
          played_together?: boolean;
          status?: Database["public"]["Enums"]["connection_status"] | null;
          updated_at?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "connection_band_details_connection_id_fkey";
            columns: ["connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "connection_band_details_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
        ];
      };
      connection_edits: {
        Row: {
          by_band: string | null;
          changes: NonNullable<Json>;
          connection_id: string;
          edited_at: string;
          edited_by: string | null;
          id: number;
        };
        ComputedFields: never;
        Insert: {
          by_band?: string | null;
          changes: NonNullable<Json>;
          connection_id: string;
          edited_at?: string;
          edited_by?: string | null;
          id?: never;
        };
        Update: {
          by_band?: string | null;
          changes?: NonNullable<Json>;
          connection_id?: string;
          edited_at?: string;
          edited_by?: string | null;
          id?: never;
        };
        Relationships: [
          {
            foreignKeyName: "connection_edits_connection_id_fkey";
            columns: ["connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["id"];
          },
        ];
      };
      connection_links: {
        Row: {
          connection_id: string;
          created_at: string;
          id: string;
          label: string | null;
          position: number;
          url: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          connection_id: string;
          created_at?: string;
          id?: string;
          label?: string | null;
          position?: number;
          url: string;
          workspace_id: string;
        };
        Update: {
          connection_id?: string;
          created_at?: string;
          id?: string;
          label?: string | null;
          position?: number;
          url?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "connection_links_workspace_id_connection_id_fkey";
            columns: ["workspace_id", "connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["workspace_id", "id"];
          },
        ];
      };
      connection_merges: {
        Row: {
          id: string;
          keep_id: string;
          log: NonNullable<Json>;
          merged_at: string;
          merged_by: string | null;
          merged_ids: string[];
          merged_summary: NonNullable<Json>;
          purged_at: string | null;
          undone_at: string | null;
          undone_by: string | null;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          id?: string;
          keep_id: string;
          log?: NonNullable<Json>;
          merged_at?: string;
          merged_by?: string | null;
          merged_ids: string[];
          merged_summary?: NonNullable<Json>;
          purged_at?: string | null;
          undone_at?: string | null;
          undone_by?: string | null;
          workspace_id: string;
        };
        Update: {
          id?: string;
          keep_id?: string;
          log?: NonNullable<Json>;
          merged_at?: string;
          merged_by?: string | null;
          merged_ids?: string[];
          merged_summary?: NonNullable<Json>;
          purged_at?: string | null;
          undone_at?: string | null;
          undone_by?: string | null;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "connection_merges_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "connection_merges_workspace_id_keep_id_fkey";
            columns: ["workspace_id", "keep_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["workspace_id", "id"];
          },
        ];
      };
      connection_not_duplicates: {
        Row: {
          connection_a: string;
          connection_b: string;
          created_at: string;
          created_by: string | null;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          connection_a: string;
          connection_b: string;
          created_at?: string;
          created_by?: string | null;
          workspace_id: string;
        };
        Update: {
          connection_a?: string;
          connection_b?: string;
          created_at?: string;
          created_by?: string | null;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "connection_not_duplicates_workspace_id_connection_a_fkey";
            columns: ["workspace_id", "connection_a"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["workspace_id", "id"];
          },
          {
            foreignKeyName: "connection_not_duplicates_workspace_id_connection_b_fkey";
            columns: ["workspace_id", "connection_b"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["workspace_id", "id"];
          },
          {
            foreignKeyName: "connection_not_duplicates_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
        ];
      };
      connection_scenes: {
        Row: {
          connection_id: string;
          created_at: string;
          scene_id: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          connection_id: string;
          created_at?: string;
          scene_id: string;
          workspace_id: string;
        };
        Update: {
          connection_id?: string;
          created_at?: string;
          scene_id?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "connection_scenes_workspace_id_connection_id_fkey";
            columns: ["workspace_id", "connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["workspace_id", "id"];
          },
          {
            foreignKeyName: "connection_scenes_workspace_id_scene_id_fkey";
            columns: ["workspace_id", "scene_id"];
            isOneToOne: false;
            referencedRelation: "scenes";
            referencedColumns: ["workspace_id", "id"];
          },
        ];
      };
      connection_status_changes: {
        Row: {
          changed_at: string;
          changed_by: string | null;
          connection_id: string;
          from_status: Database["public"]["Enums"]["connection_status"] | null;
          id: number;
          to_status: Database["public"]["Enums"]["connection_status"] | null;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          changed_at?: string;
          changed_by?: string | null;
          connection_id: string;
          from_status?: Database["public"]["Enums"]["connection_status"] | null;
          id?: never;
          to_status?: Database["public"]["Enums"]["connection_status"] | null;
          workspace_id: string;
        };
        Update: {
          changed_at?: string;
          changed_by?: string | null;
          connection_id?: string;
          from_status?: Database["public"]["Enums"]["connection_status"] | null;
          id?: never;
          to_status?: Database["public"]["Enums"]["connection_status"] | null;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "connection_status_changes_connection_id_fkey";
            columns: ["connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["id"];
          },
        ];
      };
      connections: {
        Row: {
          attributes: NonNullable<Json>;
          can_help_with: string[];
          catalog_no: number;
          created_at: string;
          created_by: string | null;
          group_type: Database["public"]["Enums"]["group_type"] | null;
          id: string;
          inactive_since: string | null;
          is_us: boolean;
          keep_private: boolean;
          kind: Database["public"]["Enums"]["connection_kind"];
          locality_id: string | null;
          merged_at: string | null;
          merged_into: string | null;
          name: string;
          person_roles: Database["public"]["Enums"]["person_role"][];
          photo_alt: string | null;
          photo_original_path: string | null;
          photo_path: string | null;
          photo_settings: Json | null;
          updated_at: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          attributes?: NonNullable<Json>;
          can_help_with?: string[];
          catalog_no: number;
          created_at?: string;
          created_by?: string | null;
          group_type?: Database["public"]["Enums"]["group_type"] | null;
          id?: string;
          inactive_since?: string | null;
          is_us?: boolean;
          keep_private?: boolean;
          kind?: Database["public"]["Enums"]["connection_kind"];
          locality_id?: string | null;
          merged_at?: string | null;
          merged_into?: string | null;
          name: string;
          person_roles?: Database["public"]["Enums"]["person_role"][];
          photo_alt?: string | null;
          photo_original_path?: string | null;
          photo_path?: string | null;
          photo_settings?: Json | null;
          updated_at?: string;
          workspace_id: string;
        };
        Update: {
          attributes?: NonNullable<Json>;
          can_help_with?: string[];
          catalog_no?: number;
          created_at?: string;
          created_by?: string | null;
          group_type?: Database["public"]["Enums"]["group_type"] | null;
          id?: string;
          inactive_since?: string | null;
          is_us?: boolean;
          keep_private?: boolean;
          kind?: Database["public"]["Enums"]["connection_kind"];
          locality_id?: string | null;
          merged_at?: string | null;
          merged_into?: string | null;
          name?: string;
          person_roles?: Database["public"]["Enums"]["person_role"][];
          photo_alt?: string | null;
          photo_original_path?: string | null;
          photo_path?: string | null;
          photo_settings?: Json | null;
          updated_at?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "connections_workspace_id_created_by_fkey";
            columns: ["workspace_id", "created_by"];
            isOneToOne: false;
            referencedRelation: "workspace_members";
            referencedColumns: ["workspace_id", "user_id"];
          },
          {
            foreignKeyName: "connections_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "connections_workspace_id_locality_id_fkey";
            columns: ["workspace_id", "locality_id"];
            isOneToOne: false;
            referencedRelation: "localities";
            referencedColumns: ["workspace_id", "id"];
          },
          {
            foreignKeyName: "connections_workspace_id_merged_into_fkey";
            columns: ["workspace_id", "merged_into"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["workspace_id", "id"];
          },
        ];
      };
      feedback: {
        Row: {
          app_version: string | null;
          band_name: string | null;
          body: string;
          created_at: string;
          error_digest: string | null;
          github_url: string | null;
          id: string;
          kind: Database["public"]["Enums"]["feedback_kind"];
          notified_at: string | null;
          path: string | null;
          screen: string | null;
          screenshot_path: string | null;
          sender_name: string;
          status: Database["public"]["Enums"]["feedback_status"];
          updated_at: string;
          user_agent: string | null;
          user_id: string | null;
          workspace_id: string | null;
        };
        ComputedFields: never;
        Insert: {
          app_version?: string | null;
          band_name?: string | null;
          body: string;
          created_at?: string;
          error_digest?: string | null;
          github_url?: string | null;
          id?: string;
          kind: Database["public"]["Enums"]["feedback_kind"];
          notified_at?: string | null;
          path?: string | null;
          screen?: string | null;
          screenshot_path?: string | null;
          sender_name: string;
          status?: Database["public"]["Enums"]["feedback_status"];
          updated_at?: string;
          user_agent?: string | null;
          user_id?: string | null;
          workspace_id?: string | null;
        };
        Update: {
          app_version?: string | null;
          band_name?: string | null;
          body?: string;
          created_at?: string;
          error_digest?: string | null;
          github_url?: string | null;
          id?: string;
          kind?: Database["public"]["Enums"]["feedback_kind"];
          notified_at?: string | null;
          path?: string | null;
          screen?: string | null;
          screenshot_path?: string | null;
          sender_name?: string;
          status?: Database["public"]["Enums"]["feedback_status"];
          updated_at?: string;
          user_agent?: string | null;
          user_id?: string | null;
          workspace_id?: string | null;
        };
        Relationships: [
          {
            foreignKeyName: "feedback_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
        ];
      };
      folded_panels: {
        Row: {
          panels: string[];
          updated_at: string;
          user_id: string;
        };
        ComputedFields: never;
        Insert: {
          panels?: string[];
          updated_at?: string;
          user_id: string;
        };
        Update: {
          panels?: string[];
          updated_at?: string;
          user_id?: string;
        };
        Relationships: [];
      };
      home_layouts: {
        Row: {
          hidden: string[];
          shown: string[];
          updated_at: string;
          user_id: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          hidden?: string[];
          shown: string[];
          updated_at?: string;
          user_id: string;
          workspace_id: string;
        };
        Update: {
          hidden?: string[];
          shown?: string[];
          updated_at?: string;
          user_id?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "home_layouts_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
        ];
      };
      imports: {
        Row: {
          connection_ids: string[];
          created_at: string;
          created_by: string | null;
          id: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          connection_ids: string[];
          created_at?: string;
          created_by?: string | null;
          id?: string;
          workspace_id: string;
        };
        Update: {
          connection_ids?: string[];
          created_at?: string;
          created_by?: string | null;
          id?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "imports_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
        ];
      };
      invite_optouts: {
        Row: {
          created_at: string;
          email: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          email: string;
        };
        Update: {
          created_at?: string;
          email?: string;
        };
        Relationships: [];
      };
      invites: {
        Row: {
          accepted_at: string | null;
          accepted_by: string | null;
          connection_id: string | null;
          created_at: string;
          email: string | null;
          expires_at: string;
          id: string;
          invited_by: string | null;
          invited_by_name: string;
          name: string | null;
          revoked_at: string | null;
          revoked_by: string | null;
          role: Database["public"]["Enums"]["member_role"];
          sent_at: string | null;
          token_hash: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          accepted_at?: string | null;
          accepted_by?: string | null;
          connection_id?: string | null;
          created_at?: string;
          email?: string | null;
          expires_at?: string;
          id?: string;
          invited_by?: string | null;
          invited_by_name: string;
          name?: string | null;
          revoked_at?: string | null;
          revoked_by?: string | null;
          role?: Database["public"]["Enums"]["member_role"];
          sent_at?: string | null;
          token_hash: string;
          workspace_id: string;
        };
        Update: {
          accepted_at?: string | null;
          accepted_by?: string | null;
          connection_id?: string | null;
          created_at?: string;
          email?: string | null;
          expires_at?: string;
          id?: string;
          invited_by?: string | null;
          invited_by_name?: string;
          name?: string | null;
          revoked_at?: string | null;
          revoked_by?: string | null;
          role?: Database["public"]["Enums"]["member_role"];
          sent_at?: string | null;
          token_hash?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "invites_connection_id_fkey";
            columns: ["connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "invites_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
        ];
      };
      localities: {
        Row: {
          country: string | null;
          country_code: string | null;
          created_at: string;
          id: string;
          latitude: number | null;
          longitude: number | null;
          name: string;
          place_id: number | null;
          region: string | null;
          region_code: string | null;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          country?: string | null;
          country_code?: string | null;
          created_at?: string;
          id?: string;
          latitude?: number | null;
          longitude?: number | null;
          name: string;
          place_id?: number | null;
          region?: string | null;
          region_code?: string | null;
          workspace_id: string;
        };
        Update: {
          country?: string | null;
          country_code?: string | null;
          created_at?: string;
          id?: string;
          latitude?: number | null;
          longitude?: number | null;
          name?: string;
          place_id?: number | null;
          region?: string | null;
          region_code?: string | null;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "localities_place_id_fkey";
            columns: ["place_id"];
            isOneToOne: false;
            referencedRelation: "places";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "localities_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
        ];
      };
      looking_for_shows: {
        Row: {
          connection_id: string;
          open_from: string;
          open_until: string;
          updated_at: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          connection_id: string;
          open_from?: string;
          open_until: string;
          updated_at?: string;
          workspace_id: string;
        };
        Update: {
          connection_id?: string;
          open_from?: string;
          open_until?: string;
          updated_at?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "looking_for_shows_connection_id_fkey";
            columns: ["connection_id"];
            isOneToOne: true;
            referencedRelation: "connections";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "looking_for_shows_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
        ];
      };
      next_actions: {
        Row: {
          assignee_id: string | null;
          closed_at: string | null;
          closed_by: string | null;
          connection_id: string;
          created_at: string;
          created_by: string | null;
          description: string;
          due_on: string | null;
          id: string;
          status: Database["public"]["Enums"]["action_status"];
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          assignee_id?: string | null;
          closed_at?: string | null;
          closed_by?: string | null;
          connection_id: string;
          created_at?: string;
          created_by?: string | null;
          description: string;
          due_on?: string | null;
          id?: string;
          status?: Database["public"]["Enums"]["action_status"];
          workspace_id: string;
        };
        Update: {
          assignee_id?: string | null;
          closed_at?: string | null;
          closed_by?: string | null;
          connection_id?: string;
          created_at?: string;
          created_by?: string | null;
          description?: string;
          due_on?: string | null;
          id?: string;
          status?: Database["public"]["Enums"]["action_status"];
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "next_actions_connection_id_fkey";
            columns: ["connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "next_actions_workspace_id_assignee_id_fkey";
            columns: ["workspace_id", "assignee_id"];
            isOneToOne: false;
            referencedRelation: "workspace_members";
            referencedColumns: ["workspace_id", "user_id"];
          },
          {
            foreignKeyName: "next_actions_workspace_id_created_by_fkey";
            columns: ["workspace_id", "created_by"];
            isOneToOne: false;
            referencedRelation: "workspace_members";
            referencedColumns: ["workspace_id", "user_id"];
          },
        ];
      };
      outreach_entries: {
        Row: {
          author_id: string | null;
          channel: Database["public"]["Enums"]["outreach_channel"];
          connection_id: string;
          created_at: string;
          id: string;
          occurred_on: string;
          summary: string;
          updated_at: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          author_id?: string | null;
          channel?: Database["public"]["Enums"]["outreach_channel"];
          connection_id: string;
          created_at?: string;
          id?: string;
          occurred_on?: string;
          summary: string;
          updated_at?: string;
          workspace_id: string;
        };
        Update: {
          author_id?: string | null;
          channel?: Database["public"]["Enums"]["outreach_channel"];
          connection_id?: string;
          created_at?: string;
          id?: string;
          occurred_on?: string;
          summary?: string;
          updated_at?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "outreach_entries_connection_id_fkey";
            columns: ["connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "outreach_entries_workspace_id_author_id_fkey";
            columns: ["workspace_id", "author_id"];
            isOneToOne: false;
            referencedRelation: "workspace_members";
            referencedColumns: ["workspace_id", "user_id"];
          },
        ];
      };
      place_aliases: {
        Row: {
          alias: string;
          created_at: string;
          created_by: string | null;
          place_id: number;
        };
        ComputedFields: never;
        Insert: {
          alias: string;
          created_at?: string;
          created_by?: string | null;
          place_id: number;
        };
        Update: {
          alias?: string;
          created_at?: string;
          created_by?: string | null;
          place_id?: number;
        };
        Relationships: [
          {
            foreignKeyName: "place_aliases_place_id_fkey";
            columns: ["place_id"];
            isOneToOne: false;
            referencedRelation: "places";
            referencedColumns: ["id"];
          },
        ];
      };
      places: {
        Row: {
          ascii_name: string;
          country_code: string;
          country_name: string;
          id: number;
          latitude: number;
          longitude: number;
          name: string;
          population: number;
          region_code: string | null;
          region_name: string | null;
        };
        ComputedFields: never;
        Insert: {
          ascii_name: string;
          country_code: string;
          country_name: string;
          id: number;
          latitude: number;
          longitude: number;
          name: string;
          population?: number;
          region_code?: string | null;
          region_name?: string | null;
        };
        Update: {
          ascii_name?: string;
          country_code?: string;
          country_name?: string;
          id?: number;
          latitude?: number;
          longitude?: number;
          name?: string;
          population?: number;
          region_code?: string | null;
          region_name?: string | null;
        };
        Relationships: [];
      };
      roster_links: {
        Row: {
          added_by: string | null;
          connection_id: string;
          created_at: string;
          id: string;
          is_current: boolean;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          added_by?: string | null;
          connection_id: string;
          created_at?: string;
          id?: string;
          is_current?: boolean;
          workspace_id: string;
        };
        Update: {
          added_by?: string | null;
          connection_id?: string;
          created_at?: string;
          id?: string;
          is_current?: boolean;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "roster_links_connection_id_fkey";
            columns: ["connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "roster_links_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
        ];
      };
      scenes: {
        Row: {
          created_at: string;
          description: string | null;
          id: string;
          locality_id: string | null;
          name: string;
          parent_id: string | null;
          town_suggestion_dismissed_at: string | null;
          updated_at: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          description?: string | null;
          id?: string;
          locality_id?: string | null;
          name: string;
          parent_id?: string | null;
          town_suggestion_dismissed_at?: string | null;
          updated_at?: string;
          workspace_id: string;
        };
        Update: {
          created_at?: string;
          description?: string | null;
          id?: string;
          locality_id?: string | null;
          name?: string;
          parent_id?: string | null;
          town_suggestion_dismissed_at?: string | null;
          updated_at?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "scenes_parent_same_workspace";
            columns: ["workspace_id", "parent_id"];
            isOneToOne: false;
            referencedRelation: "scenes";
            referencedColumns: ["workspace_id", "id"];
          },
          {
            foreignKeyName: "scenes_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "scenes_workspace_id_locality_id_fkey";
            columns: ["workspace_id", "locality_id"];
            isOneToOne: false;
            referencedRelation: "localities";
            referencedColumns: ["workspace_id", "id"];
          },
        ];
      };
      workspace_members: {
        Row: {
          connection_id: string | null;
          created_at: string;
          display_name: string;
          getting_started_dismissed_at: string | null;
          role: Database["public"]["Enums"]["member_role"];
          user_id: string;
          workspace_id: string;
        };
        ComputedFields: never;
        Insert: {
          connection_id?: string | null;
          created_at?: string;
          display_name: string;
          getting_started_dismissed_at?: string | null;
          role?: Database["public"]["Enums"]["member_role"];
          user_id: string;
          workspace_id: string;
        };
        Update: {
          connection_id?: string | null;
          created_at?: string;
          display_name?: string;
          getting_started_dismissed_at?: string | null;
          role?: Database["public"]["Enums"]["member_role"];
          user_id?: string;
          workspace_id?: string;
        };
        Relationships: [
          {
            foreignKeyName: "workspace_members_connection_fkey";
            columns: ["connection_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "workspace_members_workspace_id_fkey";
            columns: ["workspace_id"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
        ];
      };
      workspaces: {
        Row: {
          created_at: string;
          id: string;
          invited_by_workspace: string | null;
          kind: string;
          listing_id: string | null;
          name: string;
          time_zone: string;
        };
        ComputedFields: never;
        Insert: {
          created_at?: string;
          id?: string;
          invited_by_workspace?: string | null;
          kind?: string;
          listing_id?: string | null;
          name: string;
          time_zone?: string;
        };
        Update: {
          created_at?: string;
          id?: string;
          invited_by_workspace?: string | null;
          kind?: string;
          listing_id?: string | null;
          name?: string;
          time_zone?: string;
        };
        Relationships: [
          {
            foreignKeyName: "workspaces_invited_by_workspace_fkey";
            columns: ["invited_by_workspace"];
            isOneToOne: false;
            referencedRelation: "workspaces";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "workspaces_listing_id_fkey";
            columns: ["listing_id"];
            isOneToOne: false;
            referencedRelation: "connections";
            referencedColumns: ["id"];
          },
        ];
      };
    };
    Views: {
      [_ in never]: never;
    };
    Functions: {
      accept_invite: { Args: { p_display_name: string; p_token: string }; Returns: string };
      add_band_members: {
        Args: {
          p_band_id: string;
          p_locality_id?: string;
          p_played_together?: boolean;
          p_rows: Json;
          p_scene_ids?: string[];
          p_workspace_id: string;
        };
        Returns: Json;
      };
      add_place_alias: { Args: { p_alias: string; p_place_id: number }; Returns: undefined };
      apply_scene_suggestion: { Args: { p_scene_id: string }; Returns: undefined };
      band_members: {
        Args: { p_workspace_id: string };
        Returns: {
          display_name: string;
          email: string;
          joined_at: string;
          role: Database["public"]["Enums"]["member_role"];
          user_id: string;
        }[];
      };
      cancel_band_invite: { Args: { p_invite_id: string }; Returns: string };
      changelog_seen_on: { Args: Record<PropertyKey, never>; Returns: string };
      create_invite: {
        Args: {
          p_email: string;
          p_name: string;
          p_person_id?: string;
          p_role: Database["public"]["Enums"]["member_role"];
          p_workspace_id: string;
        };
        Returns: {
          existing: boolean;
          first_sent_by: string;
          invite_id: string;
          token: string;
        }[];
      };
      create_linked_connection: {
        Args: {
          p_affiliation_kind: Database["public"]["Enums"]["affiliation_kind"];
          p_group_type?: Database["public"]["Enums"]["group_type"];
          p_is_current: boolean;
          p_kind: Database["public"]["Enums"]["connection_kind"];
          p_locality_id?: string;
          p_name: string;
          p_new_is_from: boolean;
          p_other_id: string;
          p_person_roles: Database["public"]["Enums"]["person_role"][];
          p_played_together?: boolean;
          p_role?: string;
          p_scene_ids?: string[];
          p_workspace_id: string;
        };
        Returns: string;
      };
      create_my_person: { Args: { p_workspace_id: string }; Returns: string };
      directory_page: {
        Args: {
          p_after?: Json;
          p_ages?: string;
          p_archived: boolean;
          p_capacity?: string;
          p_counts?: boolean;
          p_group_type?: Database["public"]["Enums"]["group_type"];
          p_hide_avoid?: boolean;
          p_import?: string;
          p_instrument?: string;
          p_kind?: Database["public"]["Enums"]["connection_kind"];
          p_limit?: number;
          p_list_status?: Database["public"]["Enums"]["connection_status"];
          p_looking?: boolean;
          p_missing?: string;
          p_no_status?: boolean;
          p_person_role?: Database["public"]["Enums"]["person_role"];
          p_q?: string;
          p_roster?: boolean;
          p_scene_ids?: string[];
          p_scope?: string;
          p_space?: string;
          p_statuses?: Database["public"]["Enums"]["connection_status"][];
          p_town?: string;
          p_type?: string;
          p_workspace_id: string;
        };
        Returns: Json;
      };
      dismiss_getting_started: { Args: { p_workspace_id: string }; Returns: undefined };
      dismiss_moderator_welcome: { Args: Record<PropertyKey, never>; Returns: undefined };
      dismiss_scene_suggestion: { Args: { p_scene_id: string }; Returns: undefined };
      findable_people: {
        Args: { p_workspace_id: string };
        Returns: {
          added_by: string;
          connection_id: string;
          in_band: boolean;
          name: string;
        }[];
      };
      getting_started: { Args: { p_workspace_id: string }; Returns: Json };
      grant_moderator: { Args: { p_email: string }; Returns: string };
      grant_moderator_user: {
        Args: { p_user_id: string };
        Returns: {
          added: boolean;
          display_name: string;
          email: string;
        }[];
      };
      home_layout: {
        Args: { p_workspace_id: string };
        Returns: {
          hidden: string[];
          shown: string[];
        }[];
      };
      import_connections: { Args: { p_rows: Json; p_workspace_id: string }; Returns: Json };
      invitable_bandmates: {
        Args: { p_workspace_id: string };
        Returns: {
          connection_id: string;
          email: string;
          in_band: boolean;
          name: string;
        }[];
      };
      invitable_bands: {
        Args: Record<PropertyKey, never>;
        Returns: {
          added_by: string;
          connection_id: string;
          group_type: string;
          name: string;
          town: string;
        }[];
      };
      invitable_people: {
        Args: Record<PropertyKey, never>;
        Returns: {
          added_by: string;
          connection_id: string;
          keep_private: boolean;
          name: string;
        }[];
      };
      invite_band: {
        Args: {
          p_band: string;
          p_email: string;
          p_kind?: string;
          p_listing_id: string;
          p_name: string;
          p_person_id?: string;
        };
        Returns: {
          band: string;
          invite_id: string;
          kind: string;
          token: string;
          workspace_id: string;
        }[];
      };
      invite_preview: {
        Args: { p_token: string };
        Returns: {
          band: string;
          email: string;
          invited_by: string;
          kind: string;
          name: string;
          role: Database["public"]["Enums"]["member_role"];
          status: string;
        }[];
      };
      invite_roster_band: {
        Args: { p_email: string; p_listing_id: string; p_name: string; p_workspace_id: string };
        Returns: {
          band: string;
          invite_id: string;
          token: string;
          workspace_id: string;
        }[];
      };
      is_app_admin: { Args: Record<PropertyKey, never>; Returns: boolean };
      is_moderator: { Args: Record<PropertyKey, never>; Returns: boolean };
      label_roster: {
        Args: { p_workspace_id: string };
        Returns: {
          by_us: boolean;
          connection_id: string;
          invited: boolean;
          is_current: boolean;
          joined: boolean;
        }[];
      };
      leave_workspace: { Args: { p_workspace_id: string }; Returns: undefined };
      link_me_to_person: { Args: { p_connection_id: string; p_workspace_id: string }; Returns: undefined };
      list_accounts: {
        Args: Record<PropertyKey, never>;
        Returns: {
          admin: boolean;
          bands: string;
          display_name: string;
          email: string;
          moderator: boolean;
          user_id: string;
        }[];
      };
      list_bands: {
        Args: Record<PropertyKey, never>;
        Returns: {
          created_at: string;
          invite_email: string;
          invite_expires_at: string;
          invite_id: string;
          kind: string;
          listing_from: string;
          members: number;
          name: string;
          workspace_id: string;
        }[];
      };
      list_moderators: {
        Args: Record<PropertyKey, never>;
        Returns: {
          admin: boolean;
          display_name: string;
          email: string;
          granted_at: string;
          user_id: string;
        }[];
      };
      listing_claim: {
        Args: { p_connection_id: string };
        Returns: {
          band: string;
          joined: boolean;
          mine: boolean;
        }[];
      };
      listing_roster: {
        Args: { p_connection_id: string };
        Returns: {
          added_here: boolean;
          connection_id: string;
          is_current: boolean;
          name: string;
          photo_path: string;
        }[];
      };
      mark_changelog_seen: { Args: { p_on: string }; Returns: undefined };
      mark_feedback_notified: { Args: { p_id: string }; Returns: undefined };
      mark_invite_sent: { Args: { p_invite_id: string }; Returns: undefined };
      merge_connections: { Args: { p_keep: string; p_merge: string[]; p_photo?: Json }; Returns: string };
      merged_photos_due: { Args: Record<PropertyKey, never>; Returns: string[] };
      merged_target: { Args: { p_id: string }; Returns: string };
      moderate_connection: {
        Args: {
          p_attributes?: Json;
          p_can_help_with: string[];
          p_expected_updated_at?: string;
          p_group_type: Database["public"]["Enums"]["group_type"];
          p_id: string;
          p_keep_locality_id?: string;
          p_kind: Database["public"]["Enums"]["connection_kind"];
          p_links: Json;
          p_name: string;
          p_person_roles: Database["public"]["Enums"]["person_role"][];
          p_place_id?: number;
        };
        Returns: undefined;
      };
      moderator_welcome_pending: { Args: Record<PropertyKey, never>; Returns: boolean };
      my_folded_panels: { Args: Record<PropertyKey, never>; Returns: string[] };
      name_sort_key: { Args: { p_name: string }; Returns: string };
      opt_out_of_invites: { Args: { p_token: string }; Returns: undefined };
      prepare_account_deletion: { Args: Record<PropertyKey, never>; Returns: string[] };
      preview_cards: {
        Args: { p_limit?: number };
        Returns: {
          catalog_no: number;
          group_type: Database["public"]["Enums"]["group_type"];
          id: string;
          name: string;
          photo_path: string;
          scenes: string[];
          town: string;
        }[];
      };
      preview_photo_path: { Args: { p_id: string }; Returns: string };
      purge_merged_connections: { Args: Record<PropertyKey, never>; Returns: number };
      remove_member: { Args: { p_user_id: string; p_workspace_id: string }; Returns: undefined };
      remove_place_alias: { Args: { p_alias: string }; Returns: undefined };
      rename_band: { Args: { p_name: string; p_workspace_id: string }; Returns: undefined };
      renew_band_invite: { Args: { p_invite_id: string }; Returns: string };
      renew_invite_link: { Args: { p_invite_id: string }; Returns: string };
      restore_getting_started: { Args: { p_workspace_id: string }; Returns: undefined };
      revoke_invite: { Args: { p_invite_id: string }; Returns: undefined };
      revoke_moderator: { Args: { p_user_id: string }; Returns: undefined };
      role_instruments: { Args: { p_role: string }; Returns: string[] };
      roster_add: { Args: { p_connection_id: string; p_workspace_id: string }; Returns: undefined };
      roster_add_new: { Args: { p_name: string; p_workspace_id: string }; Returns: string };
      roster_remove: { Args: { p_connection_id: string; p_workspace_id: string }; Returns: undefined };
      save_connection: {
        Args: {
          p_attributes?: Json;
          p_can_help_with: string[];
          p_email?: string;
          p_expected_updated_at?: string;
          p_group_type?: Database["public"]["Enums"]["group_type"];
          p_id?: string;
          p_is_us: boolean;
          p_keep_locality_id?: string;
          p_kind: Database["public"]["Enums"]["connection_kind"];
          p_links: Json;
          p_name: string;
          p_new_scenes: string[];
          p_notes?: string;
          p_person_roles: Database["public"]["Enums"]["person_role"][];
          p_phone?: string;
          p_place_id?: number;
          p_played_together: boolean;
          p_scene_ids: string[];
          p_status: Database["public"]["Enums"]["connection_status"];
          p_workspace_id: string;
        };
        Returns: string;
      };
      scene_suggestions: {
        Args: { p_workspace_id: string };
        Returns: {
          parent_id: string;
          parent_name: string;
          place_id: number;
          scene_id: string;
          scene_name: string;
          town: string;
        }[];
      };
      search_places: {
        Args: { max_results?: number; prefer_countries?: string[]; q: string; workspace_id?: string };
        Returns: {
          ascii_name: string;
          country_code: string;
          country_name: string;
          id: number;
          latitude: number;
          longitude: number;
          name: string;
          population: number;
          region_code: string | null;
          region_name: string | null;
        }[];
        SetofOptions: {
          from: "*";
          to: "places";
          isOneToOne: false;
          isSetofReturn: true;
        };
      };
      set_home_layout: { Args: { p_hidden: string[]; p_shown: string[]; p_workspace_id: string }; Returns: undefined };
      set_keep_private: { Args: { p_ids: string[]; p_keep: boolean }; Returns: Json };
      set_looking_for_shows: { Args: { p_from: string; p_until: string; p_workspace_id: string }; Returns: undefined };
      set_member_role: {
        Args: { p_role: Database["public"]["Enums"]["member_role"]; p_user_id: string; p_workspace_id: string };
        Returns: undefined;
      };
      set_next_action: {
        Args: {
          p_assignee_id?: string;
          p_connection_id: string;
          p_description: string;
          p_due_on?: string;
          p_workspace_id?: string;
        };
        Returns: {
          assignee_id: string | null;
          closed_at: string | null;
          closed_by: string | null;
          connection_id: string;
          created_at: string;
          created_by: string | null;
          description: string;
          due_on: string | null;
          id: string;
          status: Database["public"]["Enums"]["action_status"];
          workspace_id: string;
        };
        SetofOptions: {
          from: "*";
          to: "next_actions";
          isOneToOne: true;
          isSetofReturn: false;
        };
      };
      set_not_active: { Args: { p_id: string; p_inactive: boolean }; Returns: string };
      set_panel_folded: { Args: { p_folded: boolean; p_panel: string }; Returns: undefined };
      submit_feedback: {
        Args: {
          p_app_version?: string;
          p_body: string;
          p_error_digest?: string;
          p_kind: Database["public"]["Enums"]["feedback_kind"];
          p_path?: string;
          p_screen?: string;
          p_screenshot_path?: string;
          p_user_agent?: string;
          p_workspace_id: string;
        };
        Returns: string;
      };
      suggested_bands: {
        Args: { p_preview?: boolean; p_workspace_id: string };
        Returns: {
          connection_id: string;
          knows_you: boolean;
          name: string;
          town: string;
        }[];
      };
      undo_merge: { Args: { p_merge: string }; Returns: string };
      unlink_me: { Args: { p_workspace_id: string }; Returns: undefined };
      update_feedback: {
        Args: { p_github_url?: string; p_id: string; p_status: Database["public"]["Enums"]["feedback_status"] };
        Returns: undefined;
      };
      update_my_display_name: { Args: { p_name: string }; Returns: undefined };
    };
    Enums: {
      action_status: "open" | "done" | "dropped" | "replaced";
      affiliation_kind: "member" | "works_with" | "books" | "on_label" | "related" | "other";
      connection_kind: "person" | "group";
      connection_status: "homies" | "lets_play" | "prospect" | "neutral" | "avoid";
      feedback_kind: "bug" | "idea" | "confusing" | "other";
      feedback_status: "new" | "looking" | "planned" | "done" | "wont_do";
      group_type:
        | "band"
        | "venue"
        | "label"
        | "recording_studio"
        | "production_studio"
        | "radio_station"
        | "press"
        | "promoter_collective"
        | "pr_firm"
        | "playlist"
        | "other";
      member_role: "owner" | "member";
      outreach_channel: "in_person" | "email" | "text" | "call" | "instagram" | "other_social" | "other";
      person_role:
        | "musician"
        | "dj"
        | "promoter"
        | "booker"
        | "manager"
        | "label_owner"
        | "producer"
        | "recording_engineer"
        | "live_sound_engineer"
        | "photographer"
        | "videographer"
        | "artist_designer"
        | "writer"
        | "radio_host"
        | "publicist"
        | "playlist_curator"
        | "other";
    };
    CompositeTypes: {
      [_ in never]: never;
    };
  };
};

type DatabaseWithoutInternals = Omit<Database, "__InternalSupabase">;

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">];

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    keyof (DefaultSchema["Tables"] & DefaultSchema["Views"]) | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R;
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
        Row: infer R;
      }
      ? R
      : never
    : never;

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"] | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I;
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Insert: infer I;
      }
      ? I
      : never
    : never;

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"] | { schema: keyof DatabaseWithoutInternals },
  TableName extends (DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never) = never,
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U;
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
    ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
        Update: infer U;
      }
      ? U
      : never
    : never;

export type Enums<
  DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"] | { schema: keyof DatabaseWithoutInternals },
  EnumName extends (DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never) = never,
> = DefaultSchemaEnumNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
    ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
    : never;

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    keyof DefaultSchema["CompositeTypes"] | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends (PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals;
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never) = never,
> = PublicCompositeTypeNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
    ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
    : never;

export const Constants = {
  public: {
    Enums: {
      action_status: ["open", "done", "dropped", "replaced"],
      affiliation_kind: ["member", "works_with", "books", "on_label", "related", "other"],
      connection_kind: ["person", "group"],
      connection_status: ["homies", "lets_play", "prospect", "neutral", "avoid"],
      feedback_kind: ["bug", "idea", "confusing", "other"],
      feedback_status: ["new", "looking", "planned", "done", "wont_do"],
      group_type: [
        "band",
        "venue",
        "label",
        "recording_studio",
        "production_studio",
        "radio_station",
        "press",
        "promoter_collective",
        "pr_firm",
        "playlist",
        "other",
      ],
      member_role: ["owner", "member"],
      outreach_channel: ["in_person", "email", "text", "call", "instagram", "other_social", "other"],
      person_role: [
        "musician",
        "dj",
        "promoter",
        "booker",
        "manager",
        "label_owner",
        "producer",
        "recording_engineer",
        "live_sound_engineer",
        "photographer",
        "videographer",
        "artist_designer",
        "writer",
        "radio_host",
        "publicist",
        "playlist_curator",
        "other",
      ],
    },
  },
} as const;
