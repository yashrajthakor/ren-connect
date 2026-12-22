-- Full-detail export for Admin > Valuable Members (Excel download).
-- One row per Paid Member with contact, membership, Invited By and business
-- details. Admin-only, matching the page's fullAdminOnly route and the
-- existing export_members_for_admin().
DROP FUNCTION IF EXISTS public.export_valuable_members_for_admin();

CREATE OR REPLACE FUNCTION public.export_valuable_members_for_admin()
RETURNS TABLE (
  member_id uuid,
  full_name text,
  email text,
  phone text,
  city text,
  chapter_name text,
  committee_badge text,
  account_status text,
  registered_on timestamptz,
  paid_joining_date date,
  paid_valid_through date,
  invited_by_name text,
  invited_by_phone text,
  business_name text,
  profile_type text,
  categories text[],
  services text,
  address text,
  state text,
  pincode text,
  gst_number text,
  website text,
  linkedin_url text,
  instagram_url text,
  facebook_url text
)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT
    m.id,
    m.full_name,
    m.email,
    m.phone,
    COALESCE(NULLIF(bp.city, ''), ci.name) AS city,
    ch.name AS chapter_name,
    m.committee_badge,
    m.status,
    m.created_at,
    m.paid_joining_date,
    m.paid_valid_through,
    inviter.full_name AS invited_by_name,
    inviter.phone AS invited_by_phone,
    bp.business_name,
    bp.profile_type::text,
    COALESCE((
      SELECT array_agg(bc.name ORDER BY bpc.created_at)
      FROM public.business_profiles bpx
      JOIN public.business_profile_categories bpc ON bpc.business_profile_id = bpx.id
      JOIN public.business_categories bc ON bc.id = bpc.category_id
      WHERE bpx.member_id = m.id
    ), ARRAY[]::text[]) AS categories,
    bp.services,
    bp.address,
    bp.state,
    bp.pincode::text,
    bp.gst_number,
    bp.website,
    bp.linkedin_url,
    bp.instagram_url,
    bp.facebook_url
  FROM public.members m
  LEFT JOIN public.members inviter ON inviter.id = m.invited_by_member_id
  LEFT JOIN public.cities ci ON ci.id = m.city_id
  LEFT JOIN public.chapters ch ON ch.id = m.chapter_id
  LEFT JOIN LATERAL (
    SELECT * FROM public.business_profiles bp
    WHERE bp.member_id = m.id
    ORDER BY bp.created_at ASC
    LIMIT 1
  ) bp ON true
  WHERE public.is_admin_or_super() AND m.membership_type = 'paid_member'
  ORDER BY m.full_name ASC;
$$;
GRANT EXECUTE ON FUNCTION public.export_valuable_members_for_admin() TO authenticated;
