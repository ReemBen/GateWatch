-- Supabase Database Setup for License Plate Checker
-- Run this SQL in your Supabase SQL Editor

-- Create the license_plates table
CREATE TABLE IF NOT EXISTS license_plates (
    id BIGSERIAL PRIMARY KEY,
    plate_number TEXT NOT NULL,
    added_by_user BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_license_plates_plate_number ON license_plates(plate_number);
CREATE INDEX IF NOT EXISTS idx_license_plates_created_at ON license_plates(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_license_plates_user_id ON license_plates(user_id);
CREATE INDEX IF NOT EXISTS idx_license_plates_added_by_user ON license_plates(added_by_user);

-- Enable Row Level Security (RLS)
ALTER TABLE license_plates ENABLE ROW LEVEL SECURITY;

-- Create policies for public access (adjust as needed for your security requirements)
-- Policy to allow anyone to read license plates
CREATE POLICY "Allow public read access" ON license_plates
    FOR SELECT USING (true);

-- Policy to allow anyone to insert license plates
CREATE POLICY "Allow public insert access" ON license_plates
    FOR INSERT WITH CHECK (true);

-- Policy to allow anyone to update license plates
CREATE POLICY "Allow public update access" ON license_plates
    FOR UPDATE USING (true);

-- Policy to allow anyone to delete license plates
CREATE POLICY "Allow public delete access" ON license_plates
    FOR DELETE USING (true);

-- Insert some sample data
INSERT INTO license_plates (plate_number, added_by_user, created_at, user_id) VALUES
    ('1234', false, NOW(), NULL),
    ('5678', false, NOW(), NULL),
    ('9999', false, NOW(), NULL)
ON CONFLICT DO NOTHING;

-- Grant necessary permissions
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON license_plates TO anon, authenticated;
GRANT USAGE, SELECT ON SEQUENCE license_plates_id_seq TO anon, authenticated;

