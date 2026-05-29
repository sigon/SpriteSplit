# Selection dimensions are independent of output dimensions

Selection rectangles on the source image capture arbitrary pixel regions. Output size (e.g., 32×32) is a separate global setting — each region is scaled to the output size on export, not cropped at that size from the source. This means a 180×180 selection and an 80×80 selection both export to the same target dimensions. The alternative was making selection size equal output size (like a fixed-size stamp tool), which would require the source image to already be correctly sized — not realistic for AI-generated images where sprite dimensions are inconsistent.

**Considered Options:**
- Separate selection size and output size (chosen) — flexible, handles irregular source images
- Fixed-size stamp — simpler UI but requires source images to already be pixel-perfect
