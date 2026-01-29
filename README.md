# Instacart Database Analysis

A comprehensive MySQL analysis of the Instacart grocery shopping dataset, examining customer ordering patterns, product preferences, and behavioral trends.

## Overview

This project analyzes over 3 million grocery orders from 200,000+ Instacart users to uncover insights about shopping behavior, product popularity, and customer frequency patterns.

## Key Features

- **Database Setup**: Automated data loading with proper schema design, foreign key constraints, and optimized indexes
- **Customer Behavior Analysis**: Order frequency patterns, average days between orders, and user segmentation
- **Product Insights**: Top products, aisles, and departments by order volume
- **Temporal Patterns**: Order distribution by day of week and hour of day
- **Reorder Analysis**: Tracking which products customers repeatedly purchase

## Analysis Highlights

The SQL queries provide insights on:
- Total users, orders, and product catalog size
- Shopping patterns across different days and times
- Average basket size and items per order
- Customer frequency buckets (weekly, bi-weekly, monthly shoppers)
- Reorder rates across the platform
- Top 15 most popular products, aisles, and departments

## Technical Stack

- **Database**: MySQL
- **Dataset**: Instacart Market Basket Analysis (Kaggle)
- **Key Tables**: orders, order_products, products, aisles, departments

## Files

- `InstaCartDB_Analysis.sql` - Complete SQL script for database setup and analysis queries
- `Project_WriteUp_MasonCapers.docx` - Detailed project documentation and findings
